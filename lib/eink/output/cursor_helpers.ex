defmodule Eink.Output.CursorHelpers do
  @moduledoc """
  Helper functions for cursor positioning in terminal output.

  Based on Ink's cursor-helpers.ts
  """

  @type cursor_position :: %{x: non_neg_integer(), y: non_neg_integer()}

  @show_cursor_escape "\e[?25h"
  @hide_cursor_escape "\e[?25l"

  @doc "Returns the show cursor escape sequence."
  @spec show_cursor_escape() :: String.t()
  def show_cursor_escape, do: @show_cursor_escape

  @doc "Returns the hide cursor escape sequence."
  @spec hide_cursor_escape() :: String.t()
  def hide_cursor_escape, do: @hide_cursor_escape

  @doc """
  Compare two cursor positions. Returns true if they differ.
  """
  @spec cursor_position_changed(cursor_position() | nil, cursor_position() | nil) :: boolean()
  def cursor_position_changed(nil, nil), do: false

  def cursor_position_changed(%{x: x1, y: y1}, %{x: x2, y: y2}) do
    x1 != x2 or y1 != y2
  end

  def cursor_position_changed(_, _), do: true

  @doc """
  Build escape sequence to move cursor from bottom of output to the target position and show it.
  Assumes cursor is at (col 0, line visibleLineCount) — i.e. just after the last output line.
  """
  @spec build_cursor_suffix(non_neg_integer(), cursor_position() | nil) :: String.t()
  def build_cursor_suffix(_visible_line_count, nil), do: ""

  def build_cursor_suffix(visible_line_count, %{x: x, y: y}) do
    move_up = visible_line_count - y

    if(move_up > 0, do: cursor_up(move_up), else: "") <>
      cursor_to(x) <> @show_cursor_escape
  end

  @doc """
  Build escape sequence to move cursor from previousCursorPosition back to the bottom of output.
  This must be done before eraseLines or any operation that assumes cursor is at the bottom.
  """
  @spec build_return_to_bottom(non_neg_integer(), cursor_position() | nil) :: String.t()
  def build_return_to_bottom(_previous_line_count, nil), do: ""

  def build_return_to_bottom(previous_line_count, %{y: y}) do
    down = previous_line_count - 1 - y

    if(down > 0, do: cursor_down(down), else: "") <> cursor_to(0)
  end

  @doc """
  Build the escape sequence for cursor-only updates (output unchanged, cursor moved).
  Hides cursor if it was previously shown, returns to bottom, then repositions.
  """
  @spec build_cursor_only_sequence(map()) :: String.t()
  def build_cursor_only_sequence(opts) do
    %{
      cursor_was_shown: cursor_was_shown,
      previous_line_count: previous_line_count,
      previous_cursor_position: previous_cursor_position,
      visible_line_count: visible_line_count,
      cursor_position: cursor_position
    } = opts

    hide_prefix = if cursor_was_shown, do: @hide_cursor_escape, else: ""

    return_to_bottom = build_return_to_bottom(previous_line_count, previous_cursor_position)

    cursor_suffix = build_cursor_suffix(visible_line_count, cursor_position)

    hide_prefix <> return_to_bottom <> cursor_suffix
  end

  @doc """
  Build the prefix that hides cursor and returns to bottom before erasing or rewriting.
  Returns empty string if cursor was not shown.
  """
  @spec build_return_to_bottom_prefix(boolean(), non_neg_integer(), cursor_position() | nil) ::
          String.t()
  def build_return_to_bottom_prefix(false, _previous_line_count, _previous_cursor_position),
    do: ""

  def build_return_to_bottom_prefix(true, previous_line_count, previous_cursor_position) do
    @hide_cursor_escape <> build_return_to_bottom(previous_line_count, previous_cursor_position)
  end

  defp cursor_up(n), do: "\e[#{n}A"
  defp cursor_down(n), do: "\e[#{n}B"
  defp cursor_to(col), do: "\e[#{col}G"
end
