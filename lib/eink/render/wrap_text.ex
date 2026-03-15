defmodule Eink.Render.WrapText do
  @moduledoc """
  Text wrapping and truncation for terminal output.

  Supports:
  - :wrap - wrap text at word boundaries
  - :truncate - truncate from end
  - :truncate-start - truncate from start
  - :truncate-middle - truncate from middle
  - :truncate-end - same as :truncate

  Based on Ink's wrap-text.ts
  """

  alias Eink.Output.MeasureText

  @type wrap_type :: :wrap | :truncate | :truncate_start | :truncate_middle | :truncate_end

  @doc """
  Wraps or truncates text to fit within max_width.

  Options:
  - :wrap - wrap at word boundaries (default)
  - :truncate - truncate from end
  - :truncate-start - truncate from start
  - :truncate-middle - truncate from middle
  - :truncate-end - same as :truncate
  """
  @spec wrap_text(String.t(), non_neg_integer(), wrap_type()) :: String.t()
  def wrap_text(text, max_width, wrap_type \\ :wrap)

  def wrap_text("", _max_width, _wrap_type), do: ""

  def wrap_text(text, max_width, :wrap) when is_binary(text) and is_integer(max_width) do
    wrap_ansi(text, max_width)
  end

  def wrap_text(text, max_width, wrap_type)
      when is_binary(text) and is_integer(max_width) and wrap_type in [:truncate, :truncate_end] do
    truncate_text(text, max_width, :end)
  end

  def wrap_text(text, max_width, :truncate_start)
      when is_binary(text) and is_integer(max_width) do
    truncate_text(text, max_width, :start)
  end

  def wrap_text(text, max_width, :truncate_middle)
      when is_binary(text) and is_integer(max_width) do
    truncate_text(text, max_width, :middle)
  end

  def wrap_text(text, max_width, _wrap_type) when is_binary(text) and is_integer(max_width) do
    wrap_ansi(text, max_width)
  end

  defp wrap_ansi(text, max_width) do
    lines = String.split(text, "\n")

    wrapped_lines =
      Enum.map(lines, fn line ->
        wrap_line(line, max_width)
      end)

    Enum.join(wrapped_lines, "\n")
  end

  defp wrap_line(line, max_width) do
    line_width = MeasureText.measure_width(line)

    if line_width <= max_width do
      line
    else
      do_wrap_line(line, max_width)
    end
  end

  defp do_wrap_line(line, max_width) do
    {stripped_line, prefix_codes, suffix_codes} = extract_ansi_context(line)

    words = String.split(stripped_line, " ", include_captures: true)

    {lines, current_line, current_width} =
      Enum.reduce(words, {[], "", 0}, fn word, {lines_acc, current_line_acc, current_width_acc} ->
        word_width = MeasureText.measure_width(word)

        cond do
          current_width_acc == 0 ->
            if word_width <= max_width do
              {lines_acc, word, word_width}
            else
              broken_word = break_long_word(word, max_width)
              word_lines = String.split(broken_word, "\n")
              last_line = List.last(word_lines)
              last_width = MeasureText.measure_width(last_line)
              {lines_acc ++ Enum.take(word_lines, length(word_lines) - 1), last_line, last_width}
            end

          current_width_acc + 1 + word_width <= max_width ->
            {lines_acc, current_line_acc <> " " <> word, current_width_acc + 1 + word_width}

          true ->
            new_lines = lines_acc ++ [current_line_acc]

            if word_width <= max_width do
              {new_lines, word, word_width}
            else
              broken_word = break_long_word(word, max_width)
              word_lines = String.split(broken_word, "\n")
              last_line = List.last(word_lines)
              last_width = MeasureText.measure_width(last_line)
              {new_lines ++ Enum.take(word_lines, length(word_lines) - 1), last_line, last_width}
            end
        end
      end)

    all_lines = if current_width > 0, do: lines ++ [current_line], else: lines

    all_lines
    |> Enum.map(fn l -> prefix_codes <> l <> suffix_codes end)
    |> Enum.join("\n")
  end

  defp break_long_word(word, max_width) do
    chars = String.graphemes(word)

    {lines, current_line, current_width} =
      Enum.reduce(chars, {[], "", 0}, fn char, {lines_acc, current_line_acc, current_width_acc} ->
        char_width = MeasureText.measure_width(char)

        if current_width_acc + char_width <= max_width do
          {lines_acc, current_line_acc <> char, current_width_acc + char_width}
        else
          {lines_acc ++ [current_line_acc], char, char_width}
        end
      end)

    all_lines = if current_width > 0, do: lines ++ [current_line], else: lines
    Enum.join(all_lines, "\n")
  end

  defp extract_ansi_context(text) do
    prefix_codes = extract_leading_ansi(text)
    suffix_codes = extract_trailing_ansi(text)
    stripped = strip_ansi_prefix_suffix(text, prefix_codes, suffix_codes)
    {stripped, prefix_codes, suffix_codes}
  end

  defp extract_leading_ansi(text) do
    case Regex.run(~r/^(\e\[[0-9;]*[a-zA-Z])+/, text) do
      [match | _] -> match
      _ -> ""
    end
  end

  defp extract_trailing_ansi(text) do
    case Regex.run(~r/(\e\[[0-9;]*[a-zA-Z])+$/, text) do
      [match | _] -> match
      _ -> ""
    end
  end

  defp strip_ansi_prefix_suffix(text, prefix, suffix) do
    text
    |> String.trim_leading(prefix)
    |> String.trim_trailing(suffix)
  end

  defp truncate_text(text, max_width, position) do
    text_width = MeasureText.measure_width(text)

    if text_width <= max_width do
      text
    else
      do_truncate(text, max_width, position)
    end
  end

  defp do_truncate(text, max_width, :end) do
    ellipsis = "…"
    ellipsis_width = 1
    target_width = max_width - ellipsis_width

    if target_width <= 0 do
      String.slice(text, 0, 1) <> ellipsis
    else
      truncated = take_by_width(text, target_width)
      truncated <> ellipsis
    end
  end

  defp do_truncate(text, max_width, :start) do
    ellipsis = "…"
    ellipsis_width = 1
    target_width = max_width - ellipsis_width

    if target_width <= 0 do
      ellipsis <> String.slice(text, -1, 1)
    else
      truncated = take_by_width_from_end(text, target_width)
      ellipsis <> truncated
    end
  end

  defp do_truncate(text, max_width, :middle) do
    ellipsis = "…"
    ellipsis_width = 1
    target_width = max_width - ellipsis_width

    if target_width <= 0 do
      String.slice(text, 0, 1) <> ellipsis <> String.slice(text, -1, 1)
    else
      half_width = div(target_width, 2)
      start_part = take_by_width(text, half_width)
      end_part = take_by_width_from_end(text, target_width - half_width)
      start_part <> ellipsis <> end_part
    end
  end

  defp take_by_width(text, target_width) do
    {result, _width} =
      text
      |> String.graphemes()
      |> Enum.reduce_while({"", 0}, fn grapheme, {acc, width} ->
        g_width = MeasureText.measure_width(grapheme)
        new_width = width + g_width

        if new_width <= target_width do
          {:cont, {acc <> grapheme, new_width}}
        else
          {:halt, {acc, width}}
        end
      end)

    result
  end

  defp take_by_width_from_end(text, target_width) do
    text
    |> String.graphemes()
    |> Enum.reverse()
    |> Enum.reduce_while({"", 0}, fn grapheme, {acc, width} ->
      g_width = MeasureText.measure_width(grapheme)
      new_width = width + g_width

      if new_width <= target_width do
        {:cont, {grapheme <> acc, new_width}}
      else
        {:halt, {acc, width}}
      end
    end)
  end
end
