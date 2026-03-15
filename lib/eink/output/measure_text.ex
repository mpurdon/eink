defmodule Eink.Output.MeasureText do
  @moduledoc """
  Measures the width and height of text strings for layout calculations.

  Handles:
  - ANSI escape codes (they don't count toward width)
  - Wide characters (CJK, emoji take 2 columns)
  - Multiline text (returns the widest line width)
  - Caching for performance

  Based on Ink's measure-text.ts which uses widest-line package.
  """

  use Agent

  @type measurement :: %{
          width: non_neg_integer(),
          height: non_neg_integer()
        }

  def start_link(_opts \\ []) do
    Agent.start_link(fn -> %{} end, name: __MODULE__)
  end

  @doc """
  Starts the cache if not already started.
  """
  def ensure_started do
    if Process.whereis(__MODULE__) do
      :ok
    else
      start_link()
    end
  end

  @doc """
  Measures the width and height of text.

  Returns `%{width: widest_line_width, height: line_count}`.
  Width accounts for wide characters (CJK, emoji = 2 columns).
  ANSI escape codes are ignored when calculating width.
  """
  @spec measure(String.t()) :: measurement()
  def measure("") do
    %{width: 0, height: 0}
  end

  def measure(text) when is_binary(text) do
    case get_cached(text) do
      {:ok, result} ->
        result

      :miss ->
        result = compute_measurement(text)
        put_cached(text, result)
        result
    end
  end

  @doc """
  Measures the width of a single line (no newlines).
  ANSI codes and wide characters are properly handled.
  """
  @spec measure_width(String.t()) :: non_neg_integer()
  def measure_width(line) when is_binary(line) do
    line
    |> strip_ansi()
    |> string_width()
  end

  @doc """
  Returns the widest line width in a multiline string.
  """
  @spec widest_line(String.t()) :: non_neg_integer()
  def widest_line(text) when is_binary(text) do
    text
    |> String.split("\n")
    |> Enum.map(&measure_width/1)
    |> Enum.max(fn -> 0 end)
  end

  @doc """
  Clears the measurement cache.
  """
  @spec clear_cache() :: :ok
  def clear_cache do
    Agent.update(__MODULE__, fn _ -> %{} end)
  end

  @doc """
  Returns the current cache size.
  """
  @spec cache_size() :: non_neg_integer()
  def cache_size do
    Agent.get(__MODULE__, &map_size/1)
  end

  defp compute_measurement(text) do
    lines = String.split(text, "\n")
    height = length(lines)
    width = widest_line(text)

    %{width: width, height: height}
  end

  defp get_cached(text) do
    ensure_started()

    Agent.get(__MODULE__, fn cache -> Map.get(cache, text) end)
    |> case do
      nil -> :miss
      result -> {:ok, result}
    end
  end

  defp put_cached(text, result) do
    ensure_started()
    Agent.update(__MODULE__, fn cache -> Map.put(cache, text, result) end)
  end

  @doc """
  Strips ANSI escape sequences from text.
  """
  @spec strip_ansi(String.t()) :: String.t()
  def strip_ansi(text) when is_binary(text) do
    text
    |> String.replace(~r/\e\[[0-9;]*[a-zA-Z]/, "")
    |> String.replace(~r/\e\][^\x07\e]*(?:\x07|\e\\)/, "")
    |> String.replace(~r/\e[PX^_][^\e]*(?:\e\\|\x9c)?/, "")
    |> String.replace(~r/\e[\[\]OPX^_][^\x07]*\x07?/, "")
  end

  @doc """
  Calculates the display width of a string, accounting for:
  - Wide characters (CJK, emoji = 2 columns)
  - Zero-width characters (combining marks, variation selectors)
  - Control characters (0 width)
  """
  @spec string_width(String.t()) :: non_neg_integer()
  def string_width(string) when is_binary(string) do
    string
    |> strip_ansi()
    |> String.to_charlist()
    |> calculate_width_from_codepoints(0, false)
  end

  defp calculate_width_from_codepoints([], width, _prev_was_wide), do: width

  defp calculate_width_from_codepoints([cp | rest], width, prev_was_wide) do
    w = get_codepoint_width(cp, prev_was_wide)
    calculate_width_from_codepoints(rest, width + w, w == 2)
  end

  @doc """
  Calculates the width of a single grapheme.

  Returns:
  - 2 for wide characters (CJK, emoji)
  - 0 for zero-width characters (combining marks, variation selectors)
  - 1 for regular ASCII characters
  """
  @spec grapheme_width(String.t(), boolean()) :: non_neg_integer()
  def grapheme_width(grapheme, prev_was_fullwidth \\ false)

  def grapheme_width(grapheme, prev_was_fullwidth) do
    codepoints = String.to_charlist(grapheme)
    codepoint = List.first(codepoints) || 0
    get_codepoint_width(codepoint, prev_was_fullwidth)
  end

  defp get_codepoint_width(codepoint, prev_was_wide) do
    cond do
      codepoint in 0xFE00..0xFE0F ->
        0

      codepoint == 0xFE0E ->
        if(prev_was_wide, do: 0, else: 1)

      codepoint in 0x0300..0x036F or
        codepoint in 0x1AB0..0x1AFF or
        codepoint in 0x1DC0..0x1DFF or
        codepoint in 0x20D0..0x20FF or
          codepoint in 0xFE20..0xFE2F ->
        0

      codepoint in 0x1F600..0x1F64F or
        codepoint in 0x1F300..0x1F5FF or
        codepoint in 0x1F680..0x1F6FF or
        codepoint in 0x1F1E6..0x1F1FF or
        codepoint in 0x2600..0x26FF or
        codepoint in 0x2700..0x27BF or
        codepoint in 0x1F900..0x1FAFF or
        codepoint in 0x2300..0x23FF or
          codepoint >= 0x1F004 ->
        2

      codepoint in 0x1100..0x115F or
        codepoint in 0x231A..0x231B or
        codepoint in 0x2329..0x232A or
        codepoint in 0x2E80..0x2E99 or
        codepoint in 0x2E9B..0x2EF3 or
        codepoint in 0x2F00..0x2FD5 or
        codepoint in 0x2FF0..0x2FFB or
        codepoint in 0x3000..0x303E or
        codepoint in 0x3041..0x3096 or
        codepoint in 0x3099..0x30FF or
        codepoint in 0x3105..0x312F or
        codepoint in 0x3131..0x318E or
        codepoint in 0x3190..0x31BA or
        codepoint in 0x31C0..0x31E3 or
        codepoint in 0x31F0..0x321E or
        codepoint in 0x3220..0x3247 or
        codepoint in 0x3250..0x4DBF or
        codepoint in 0x4E00..0xA48C or
        codepoint in 0xA490..0xA4C6 or
        codepoint in 0xA960..0xA97C or
        codepoint in 0xAC00..0xD7A3 or
        codepoint in 0xD7B0..0xD7C6 or
        codepoint in 0xD7CB..0xD7FB or
        codepoint in 0xF900..0xFAFF or
        codepoint in 0xFE10..0xFE19 or
        codepoint in 0xFE30..0xFE52 or
        codepoint in 0xFE54..0xFE66 or
        codepoint in 0xFE68..0xFE6B or
        codepoint in 0xFF01..0xFF60 or
        codepoint in 0xFFE0..0xFFE6 or
        codepoint in 0x16FE0..0x16FE4 or
        codepoint in 0x16FF0..0x16FF1 or
        codepoint in 0x17000..0x187F7 or
        codepoint in 0x18800..0x18CD5 or
        codepoint in 0x18D00..0x18D08 or
        codepoint in 0x1AFF0..0x1AFF3 or
        codepoint in 0x1AFF5..0x1AFFB or
        codepoint in 0x1AFFD..0x1AFFE or
        codepoint in 0x1B000..0x1B122 or
        codepoint in 0x1B150..0x1B152 or
        codepoint in 0x1B164..0x1B167 or
        codepoint in 0x1B170..0x1B2FB or
        codepoint in 0x1F200..0x1F202 or
        codepoint in 0x1F210..0x1F23B or
        codepoint in 0x1F240..0x1F248 or
        codepoint in 0x1F250..0x1F251 or
        codepoint in 0x1F260..0x1F265 or
        codepoint in 0x1F300..0x1F5FF or
        codepoint in 0x20000..0x2FFFD or
          codepoint in 0x30000..0x3FFFD ->
        2

      codepoint < 32 or codepoint == 127 ->
        0

      true ->
        1
    end
  end
end
