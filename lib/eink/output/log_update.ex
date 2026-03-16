defmodule Eink.Output.LogUpdate do
  @moduledoc """
  Terminal output management with cursor positioning support.

  Provides both standard and incremental rendering modes:
  - Standard: Clear previous output and rewrite
  - Incremental: Only update changed lines for smoother updates

  Based on Ink's log-update.ts
  """

  alias Eink.Output.CursorHelpers

  @type cursor_position :: %{x: non_neg_integer(), y: non_neg_integer()}

  @type state :: %{
          stream: pid(),
          show_cursor: boolean(),
          incremental: boolean(),
          previous_output: String.t(),
          previous_lines: [String.t()],
          previous_line_count: non_neg_integer(),
          cursor_position: cursor_position() | nil,
          cursor_dirty: boolean(),
          previous_cursor_position: cursor_position() | nil,
          cursor_was_shown: boolean(),
          has_hidden_cursor: boolean()
        }

  @doc """
  Creates a new log update instance.
  """
  @spec create(pid(), keyword()) :: state()
  def create(stream, opts \\ []) do
    show_cursor = Keyword.get(opts, :show_cursor, false)
    incremental = Keyword.get(opts, :incremental, false)

    %{
      stream: stream,
      show_cursor: show_cursor,
      incremental: incremental,
      previous_output: "",
      previous_lines: [],
      previous_line_count: 0,
      cursor_position: nil,
      cursor_dirty: false,
      previous_cursor_position: nil,
      cursor_was_shown: false,
      has_hidden_cursor: false
    }
  end

  @doc """
  Renders output to the stream. Returns true if write occurred.
  """
  @spec render(state(), String.t()) :: {state(), boolean()}
  def render(state, str) do
    if state.incremental do
      render_incremental(state, str)
    else
      render_standard(state, str)
    end
  end

  defp render_standard(state, str) do
    active_cursor = get_active_cursor(state)
    state = %{state | cursor_dirty: false}

    cursor_changed =
      CursorHelpers.cursor_position_changed(active_cursor, state.previous_cursor_position)

    if not has_changes?(str, active_cursor, state.previous_output, state.previous_cursor_position) do
      {state, false}
    else
      lines = String.split(str, "\n")
      visible_count = visible_line_count(lines, str)
      cursor_suffix = CursorHelpers.build_cursor_suffix(visible_count, active_cursor)

      if str == state.previous_output and cursor_changed do
        write(state.stream, build_cursor_only_sequence(state, visible_count, active_cursor))
        state = update_cursor_state(state, active_cursor)
        {state, true}
      else
        return_prefix =
          CursorHelpers.build_return_to_bottom_prefix(
            state.cursor_was_shown,
            state.previous_line_count,
            state.previous_cursor_position
          )

        erase = erase_lines(state.previous_line_count)
        write(state.stream, return_prefix <> erase <> str <> cursor_suffix)

        state = %{state | previous_output: str, previous_line_count: length(lines)}
        state = update_cursor_state(state, active_cursor)
        {state, true}
      end
    end
  end

  defp render_incremental(state, str) do
    active_cursor = get_active_cursor(state)
    state = %{state | cursor_dirty: false}

    cursor_changed =
      CursorHelpers.cursor_position_changed(active_cursor, state.previous_cursor_position)

    if not has_changes?(str, active_cursor, state.previous_output, state.previous_cursor_position) do
      {state, false}
    else
      next_lines = String.split(str, "\n")
      visible_count = visible_line_count(next_lines, str)
      previous_visible = visible_line_count(state.previous_lines, state.previous_output)

      if str == state.previous_output and cursor_changed do
        write(state.stream, build_cursor_only_sequence(state, visible_count, active_cursor))
        state = update_cursor_state(state, active_cursor)
        {state, true}
      else
        return_prefix =
          CursorHelpers.build_return_to_bottom_prefix(
            state.cursor_was_shown,
            length(state.previous_lines),
            state.previous_cursor_position
          )

        if str == "\n" or state.previous_output == "" do
          cursor_suffix = CursorHelpers.build_cursor_suffix(visible_count, active_cursor)

          write(
            state.stream,
            return_prefix <> erase_lines(length(state.previous_lines)) <> str <> cursor_suffix
          )

          state = %{state | previous_output: str, previous_lines: next_lines}
          state = update_cursor_state(state, active_cursor)
          {state, true}
        else
          render_incremental_update(
            state,
            str,
            next_lines,
            visible_count,
            previous_visible,
            return_prefix,
            active_cursor
          )
        end
      end
    end
  end

  defp render_incremental_update(
         state,
         str,
         next_lines,
         visible_count,
         previous_visible,
         return_prefix,
         active_cursor
       ) do
    has_trailing_newline = String.ends_with?(str, "\n")

    buffer = [return_prefix]

    buffer =
      if visible_count < previous_visible do
        previous_had_trailing_newline = String.ends_with?(state.previous_output, "\n")
        extra_slot = if previous_had_trailing_newline, do: 1, else: 0

        buffer ++
          [erase_lines(previous_visible - visible_count + extra_slot), cursor_up(visible_count)]
      else
        buffer ++ [cursor_up(previous_visible - 1)]
      end

    buffer =
      build_line_updates(
        buffer,
        next_lines,
        visible_count,
        state.previous_lines,
        has_trailing_newline
      )

    cursor_suffix = CursorHelpers.build_cursor_suffix(visible_count, active_cursor)
    buffer = buffer ++ [cursor_suffix]

    write(state.stream, IO.iodata_to_binary(buffer))

    state = %{state | previous_output: str, previous_lines: next_lines}
    state = update_cursor_state(state, active_cursor)
    {state, true}
  end

  defp build_line_updates(buffer, next_lines, visible_count, previous_lines, has_trailing_newline) do
    next_lines
    |> Enum.with_index()
    |> Enum.reduce(buffer, fn {line, i}, acc ->
      is_last_line = i == visible_count - 1
      previous_line = Enum.at(previous_lines, i)

      if line == previous_line do
        if not is_last_line or has_trailing_newline do
          acc ++ [cursor_next_line()]
        else
          acc
        end
      else
        line_output = cursor_to(0) <> line <> erase_end_line()

        line_output =
          if is_last_line and not has_trailing_newline do
            line_output
          else
            line_output <> "\n"
          end

        acc ++ [line_output]
      end
    end)
  end

  @doc """
  Clears the output from the terminal and resets state.
  """
  @spec clear(state()) :: state()
  def clear(state) do
    return_prefix =
      CursorHelpers.build_return_to_bottom_prefix(
        state.cursor_was_shown,
        length(state.previous_lines),
        state.previous_cursor_position
      )

    write(state.stream, return_prefix <> erase_lines(length(state.previous_lines)))

    %{
      state
      | previous_output: "",
        previous_lines: [],
        previous_line_count: 0,
        previous_cursor_position: nil,
        cursor_was_shown: false
    }
  end

  @doc """
  Signals completion and shows cursor if needed.
  """
  @spec done(state()) :: state()
  def done(state) do
    new_state = %{
      state
      | previous_output: "",
        previous_lines: [],
        previous_line_count: 0,
        previous_cursor_position: nil,
        cursor_was_shown: false
    }

    if not state.show_cursor and state.has_hidden_cursor do
      write(state.stream, CursorHelpers.show_cursor_escape())
      %{new_state | has_hidden_cursor: false}
    else
      new_state
    end
  end

  @doc """
  Resets state without clearing the terminal.
  """
  @spec reset(state()) :: state()
  def reset(state) do
    %{
      state
      | previous_output: "",
        previous_lines: [],
        previous_line_count: 0,
        previous_cursor_position: nil,
        cursor_was_shown: false
    }
  end

  @doc """
  Syncs internal state with terminal content (e.g., after external clear).
  Writes cursor position if dirty.
  """
  @spec sync(state(), String.t()) :: state()
  def sync(state, str) do
    active_cursor = get_active_cursor(state)
    lines = String.split(str, "\n")

    new_state = %{
      state
      | cursor_dirty: false,
        previous_output: str,
        previous_lines: lines,
        previous_line_count: length(lines)
    }

    if is_nil(active_cursor) and state.cursor_was_shown do
      write(state.stream, CursorHelpers.hide_cursor_escape())
      %{new_state | cursor_was_shown: false}
    else
      if active_cursor do
        visible_count = visible_line_count(lines, str)
        write(state.stream, CursorHelpers.build_cursor_suffix(visible_count, active_cursor))
      end

      update_cursor_state(new_state, active_cursor)
    end
  end

  @doc """
  Sets the cursor position for the next render.
  """
  @spec set_cursor_position(state(), cursor_position() | nil) :: state()
  def set_cursor_position(state, position) do
    %{state | cursor_position: position, cursor_dirty: true}
  end

  @doc """
  Returns whether the cursor position has changed since last render.
  """
  @spec is_cursor_dirty(state()) :: boolean()
  def is_cursor_dirty(state), do: state.cursor_dirty

  @doc """
  Returns whether rendering would produce output changes.
  """
  @spec will_render(state(), String.t()) :: boolean()
  def will_render(state, str) do
    active_cursor = get_active_cursor(state)
    has_changes?(str, active_cursor, state.previous_output, state.previous_cursor_position)
  end

  defp get_active_cursor(state) do
    if state.cursor_dirty, do: state.cursor_position, else: nil
  end

  defp has_changes?(str, active_cursor, previous_output, previous_cursor_position) do
    cursor_changed =
      CursorHelpers.cursor_position_changed(active_cursor, previous_cursor_position)

    str != previous_output or cursor_changed
  end

  defp visible_line_count(lines, str) do
    if String.ends_with?(str, "\n") do
      length(lines) - 1
    else
      length(lines)
    end
  end

  defp update_cursor_state(state, active_cursor) do
    %{
      state
      | previous_cursor_position:
          if(active_cursor, do: Map.from_struct(active_cursor), else: nil),
        cursor_was_shown: not is_nil(active_cursor)
    }
  end

  defp build_cursor_only_sequence(state, visible_count, active_cursor) do
    CursorHelpers.build_cursor_only_sequence(%{
      cursor_was_shown: state.cursor_was_shown,
      previous_line_count: state.previous_line_count,
      previous_cursor_position: state.previous_cursor_position,
      visible_line_count: visible_count,
      cursor_position: active_cursor
    })
  end

  defp erase_lines(n), do: "\e[#{n}J"
  defp erase_end_line, do: "\e[K"
  defp cursor_up(n), do: "\e[#{n}A"
  defp cursor_down(n), do: "\e[#{n}B"
  defp cursor_to(col), do: "\e[#{col}G"
  defp cursor_next_line, do: "\e[E"

  defp write(stream, data) do
    Eink.TestSupport.MockStdout.write(stream, data)
    :ok
  end
end
