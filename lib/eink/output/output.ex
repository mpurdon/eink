defmodule Eink.Output do
  @moduledoc """
  Virtual output canvas for rendering TUI elements.

  Handles:
  - Write operations at (x, y) positions
  - Clipping regions for overflow handling
  - Text measurement and caching
  - ANSI escape sequence handling

  Based on Ink's output.ts
  """

  alias Eink.Output.MeasureText

  @type styled_char :: %{
          type: :char,
          value: String.t(),
          width: non_neg_integer(),
          styles: map()
        }

  @type clip :: %{
          x1: number() | nil,
          x2: number() | nil,
          y1: number() | nil,
          y2: number() | nil
        }

  @type write_operation :: %{
          type: :write,
          x: non_neg_integer(),
          y: non_neg_integer(),
          text: String.t(),
          transformers: [function()]
        }

  @type clip_operation :: %{
          type: :clip,
          clip: clip()
        }

  @type unclip_operation :: %{
          type: :unclip
        }

  @type operation :: write_operation() | clip_operation() | unclip_operation()

  @type t :: %__MODULE__{
          width: non_neg_integer(),
          height: non_neg_integer(),
          operations: [operation()],
          caches: caches()
        }

  @type caches :: %{
          widths: %{String.t() => non_neg_integer()},
          block_widths: %{String.t() => non_neg_integer()},
          styled_chars: %{String.t() => [styled_char()]}
        }

  defstruct [:width, :height, operations: [], caches: nil]

  @doc """
  Creates a new Output canvas with the given dimensions.
  """
  @spec new(non_neg_integer(), non_neg_integer()) :: t()
  def new(width, height) do
    %__MODULE__{
      width: width,
      height: height,
      operations: [],
      caches: %{
        widths: %{},
        block_widths: %{},
        styled_chars: %{}
      }
    }
  end

  @doc """
  Writes text at the specified position.

  Options:
  - `:transformers` - list of transformer functions to apply toeach line
  """
  @spec write(t(), non_neg_integer(), non_neg_integer(), String.t(), keyword()) :: t()
  def write(%__MODULE__{} = output, x, y, text, opts \\ []) do
    if text == "" or is_nil(text) do
      output
    else
      transformers = Keyword.get(opts, :transformers, [])

      operation = %{
        type: :write,
        x: x,
        y: y,
        text: text,
        transformers: transformers
      }

      %{output | operations: output.operations ++ [operation]}
    end
  end

  @doc """
  Pushes a clipping region onto the stack.
  """
  @spec clip(t(), clip()) :: t()
  def clip(%__MODULE__{} = output, clip) do
    operation = %{
      type: :clip,
      clip: clip
    }

    %{output | operations: output.operations ++ [operation]}
  end

  @doc """
  Removes the most recent clipping region.
  """
  @spec unclip(t()) :: t()
  def unclip(%__MODULE__{} = output) do
    operation = %{type: :unclip}
    %{output | operations: output.operations ++ [operation]}
  end

  @doc """
  Renders the output to a string.
  Returns `{output_string, height}`.
  """
  @spec get(t()) :: {String.t(), non_neg_integer()}
  def get(%__MODULE__{} = output) do
    canvas = init_canvas(output.width, output.height)
    clips = []

    {canvas, _clips} =
      Enum.reduce(output.operations, {canvas, clips}, fn operation, {canvas_acc, clips_acc} ->
        case operation.type do
          :clip ->
            {canvas_acc, clips_acc ++ [operation.clip]}

          :unclip ->
            {canvas_acc, if(clips_acc == [], do: [], else: List.delete_at(clips_acc, -1))}

          :write ->
            process_write(output, operation, canvas_acc, clips_acc)
        end
      end)

    rendered = canvas_to_string(canvas)
    {rendered, output.height}
  end

  defp init_canvas(width, height) do
    for _y <- 0..(height - 1) do
      for _x <- 0..(width - 1) do
        %{type: :char, value: " ", width: 1, styles: %{}}
      end
    end
  end

  defp process_write(output, operation, canvas, clips) do
    %{
      x: x,
      y: y,
      text: text,
      transformers: transformers
    } = operation

    lines = String.split(text, "\n")
    clip = List.last(clips)

    {lines, x, y} = apply_clip(lines, x, y, output.width, output.height, clip)

    {canvas, _} =
      Enum.reduce(Enum.with_index(lines), {canvas, y}, fn {line, line_index},
                                                          {canvas_acc, y_acc} ->
        current_line = Enum.at(canvas_acc, y_acc, nil)

        if is_nil(current_line) do
          {canvas_acc, y_acc + 1}
        else
          transformed_line = apply_transformers(line, transformers, line_index)
          chars = to_styled_chars(transformed_line)

          {canvas_acc, _} =
            Enum.reduce(chars, {canvas_acc, x}, fn char, {canvas_inner, x_acc} ->
              char_width = max(1, MeasureText.measure_width(char.value))

              updated_line =
                canvas_inner
                |> Enum.at(y_acc)
                |> List.update_at(x_acc, fn _ -> %{char | width: char_width} end)

              canvas_updated = List.update_at(canvas_inner, y_acc, fn _ -> updated_line end)

              if char_width > 1 do
                canvas_updated =
                  Enum.reduce(1..(char_width - 1), canvas_updated, fn offset, canvas_tmp ->
                    line_at_y = Enum.at(canvas_tmp, y_acc)

                    updated_line_at_y =
                      List.update_at(line_at_y, x_acc + offset, fn _ ->
                        %{type: :char, value: "", width: 0, styles: char.styles}
                      end)

                    List.update_at(canvas_tmp, y_acc, fn _ -> updated_line_at_y end)
                  end)

                {canvas_updated, x_acc + char_width}
              else
                {canvas_updated, x_acc + char_width}
              end
            end)

          {canvas_acc, y_acc + 1}
        end
      end)

    {canvas, clips}
  end

  defp apply_clip(lines, x, y, width, height, nil) do
    {lines, x, y}
  end

  defp apply_clip(lines, x, y, width, height, clip) do
    x1 = clip[:x1]
    x2 = clip[:x2]
    y1 = clip[:y1]
    y2 = clip[:y2]

    clip_horizontally = not is_nil(x1) and not is_nil(x2)
    clip_vertically = not is_nil(y1) and not is_nil(y2)

    widest_line = MeasureText.widest_line(Enum.join(lines, "\n"))

    if clip_horizontally and (x + widest_line < x1 or x > x2) do
      {[], x, y}
    else
      if clip_vertically and (y + length(lines) < y1 or y > y2) do
        {[], x, y}
      else
        lines =
          if clip_horizontally do
            Enum.map(lines, fn line ->
              from = if x < x1, do: x1 - x, else: 0
              line_width = MeasureText.measure_width(line)
              to_eff = if x + line_width > x2, do: x2 - x, else: line_width
              slice_ansi(line, from, to_eff)
            end)
          else
            lines
          end

        x = if clip_horizontally and x < x1, do: x1, else: x

        {lines, y} =
          if clip_vertically do
            from_line = if y < y1, do: y1 - y, else: 0
            to_line = if y + length(lines) > y2, do: y2 - y, else: length(lines)
            new_lines = Enum.slice(lines, from_line, max(0, to_line - from_line))
            new_y = if y < y1, do: y1, else: y
            {new_lines, new_y}
          else
            {lines, y}
          end

        {lines, x, y}
      end
    end
  end

  defp slice_ansi(string, start, finish) do
    text = strip_ansi(string)
    visible_text = String.slice(text, start, max(0, finish - start))

    ansi_codes = extract_ansi_codes(string)

    prefix_ansi =
      ansi_codes
      |> Enum.take_while(fn _ -> true end)
      |> Enum.join()

    prefix_ansi <> visible_text <> "\e[0m"
  end

  defp strip_ansi(string) do
    Regex.replace(~r/\e\[[0-9;]*[a-zA-Z]/, string, "")
  end

  defp extract_ansi_codes(string) do
    Regex.scan(~r/\e\[[0-9;]*[a-zA-Z]/, string)
    |> List.flatten()
  end

  defp apply_transformers(line, transformers, index) do
    Enum.reduce(transformers, line, fn transformer, acc ->
      transformer.(acc, index)
    end)
  end

  defp to_styled_chars(line) do
    {chars, _current_styles} =
      line
      |> String.graphemes()
      |> Enum.reduce({[], %{}}, fn grapheme, {chars_acc, styles_acc} ->
        if is_ansi_code?(grapheme) do
          {chars_acc, update_styles(styles_acc, grapheme)}
        else
          char = %{type: :char, value: grapheme, width: 1, styles: styles_acc}
          {chars_acc ++ [char], styles_acc}
        end
      end)

    chars
  end

  defp is_ansi_code?(string) do
    String.starts_with?(string, "\e[")
  end

  defp update_styles(styles, _ansi_code) do
    styles
  end

  defp canvas_to_string(canvas) do
    canvas
    |> Enum.map(fn row ->
      row
      |> Enum.filter(&(&1 != nil))
      |> Enum.map(& &1.value)
      |> Enum.join()
      |> String.trim_trailing()
    end)
    |> Enum.join("\n")
  end

  @doc """
  Gets the width of a string, using cache.
  """
  @spec get_string_width(t(), String.t()) :: non_neg_integer()
  def get_string_width(%__MODULE__{caches: caches} = _output, text) do
    case Map.get(caches.widths, text) do
      nil ->
        width = MeasureText.measure_width(text)
        width

      width ->
        width
    end
  end

  @doc """
  Gets the widest line width in a multiline text, using cache.
  """
  @spec get_widest_line(t(), String.t()) :: non_neg_integer()
  def get_widest_line(%__MODULE__{caches: caches} = _output, text) do
    case Map.get(caches.block_widths, text) do
      nil ->
        width = MeasureText.widest_line(text)
        width

      width ->
        width
    end
  end
end
