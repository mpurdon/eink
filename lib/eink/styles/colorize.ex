defmodule Eink.Styles.Colorize do
  @moduledoc """
  Applies foreground and background colors to text strings.

  Supports:
  - Named colors (black, red, green, yellow, blue, magenta, cyan, white, etc.)
  - Hex colors (#RRGGBB)
  - RGB colors (rgb(r, g, b))
  - ANSI256 colors (ansi256(n))

  Based on Ink's colorize.ts
  """

  @type color_type :: :foreground | :background

  @named_foreground_colors %{
    "black" => "\e[30m",
    "red" => "\e[31m",
    "green" => "\e[32m",
    "yellow" => "\e[33m",
    "blue" => "\e[34m",
    "magenta" => "\e[35m",
    "cyan" => "\e[36m",
    "white" => "\e[37m",
    "gray" => "\e[90m",
    "grey" => "\e[90m",
    "blackBright" => "\e[90m",
    "redBright" => "\e[91m",
    "greenBright" => "\e[92m",
    "yellowBright" => "\e[93m",
    "blueBright" => "\e[94m",
    "magentaBright" => "\e[95m",
    "cyanBright" => "\e[96m",
    "whiteBright" => "\e[97m"
  }

  @named_background_colors %{
    "black" => "\e[40m",
    "red" => "\e[41m",
    "green" => "\e[42m",
    "yellow" => "\e[43m",
    "blue" => "\e[44m",
    "magenta" => "\e[45m",
    "cyan" => "\e[46m",
    "white" => "\e[47m",
    "gray" => "\e[100m",
    "grey" => "\e[100m",
    "blackBright" => "\e[100m",
    "redBright" => "\e[101m",
    "greenBright" => "\e[102m",
    "yellowBright" => "\e[103m",
    "blueBright" => "\e[104m",
    "magentaBright" => "\e[105m",
    "cyanBright" => "\e[106m",
    "whiteBright" => "\e[107m"
  }

  @rgb_regex ~r/^rgb\s*\(\s*(\d+)\s*,\s*(\d+)\s*,\s*(\d+)\s*\)$/
  @ansi256_regex ~r/^ansi256\s*\(\s*(\d+)\s*\)$/

  @spec colorize(String.t(), String.t() | nil, color_type()) :: String.t()
  def colorize(str, nil, _type), do: str

  def colorize(str, color, :foreground) do
    apply_color(str, color, false)
  end

  def colorize(str, color, :background) do
    apply_color(str, color, true)
  end

  @spec foreground(String.t(), String.t() | nil) :: String.t()
  def foreground(str, nil), do: str
  def foreground(str, color), do: colorize(str, color, :foreground)

  @spec background(String.t(), String.t() | nil) :: String.t()
  def background(str, nil), do: str
  def background(str, color), do: colorize(str, color, :background)

  defp apply_color(str, color, is_background) do
    cond do
      String.starts_with?(color, "#") ->
        apply_hex_color(str, color, is_background)

      String.starts_with?(color, "ansi256") ->
        apply_ansi256_color(str, color, is_background)

      String.starts_with?(color, "rgb") ->
        apply_rgb_color(str, color, is_background)

      Map.has_key?(@named_foreground_colors, color) ->
        apply_named_color(str, color, is_background)

      true ->
        str
    end
  end

  defp apply_named_color(str, color, false) do
    case Map.get(@named_foreground_colors, color) do
      nil -> str
      code -> code <> str <> "\e[39m"
    end
  end

  defp apply_named_color(str, color, true) do
    capitalized = String.capitalize(color)
    bg_key = "bg" <> capitalized

    case Map.get(@named_background_colors, color) do
      nil ->
        case Map.get(@named_background_colors, bg_key) do
          nil -> str
          code -> code <> str <> "\e[49m"
        end

      code ->
        code <> str <> "\e[49m"
    end
  end

  defp apply_hex_color(str, color, is_background) do
    case parse_hex_color(color) do
      {:ok, r, g, b} ->
        if is_background do
          "\e[48;2;#{r};#{g};#{b}m" <> str <> "\e[49m"
        else
          "\e[38;2;#{r};#{g};#{b}m" <> str <> "\e[39m"
        end

      :error ->
        str
    end
  end

  defp parse_hex_color("#" <> hex) when byte_size(hex) == 6 do
    case Integer.parse(hex, 16) do
      {value, ""} ->
        r = Bitwise.bsr(value, 16) |> Bitwise.band(0xFF)
        g = Bitwise.bsr(value, 8) |> Bitwise.band(0xFF)
        b = Bitwise.band(value, 0xFF)
        {:ok, r, g, b}

      _ ->
        :error
    end
  end

  defp parse_hex_color(_), do: :error

  defp apply_rgb_color(str, color, is_background) do
    case Regex.run(@rgb_regex, color) do
      [_, r_str, g_str, b_str] ->
        r = String.to_integer(r_str)
        g = String.to_integer(g_str)
        b = String.to_integer(b_str)

        if is_background do
          "\e[48;2;#{r};#{g};#{b}m" <> str <> "\e[49m"
        else
          "\e[38;2;#{r};#{g};#{b}m" <> str <> "\e[39m"
        end

      _ ->
        str
    end
  end

  defp apply_ansi256_color(str, color, is_background) do
    case Regex.run(@ansi256_regex, color) do
      [_, value_str] ->
        value = String.to_integer(value_str)

        if is_background do
          "\e[48;5;#{value}m" <> str <> "\e[49m"
        else
          "\e[38;5;#{value}m" <> str <> "\e[39m"
        end

      _ ->
        str
    end
  end

  @doc """
  Applies dim style to text.
  """
  @spec dim(String.t()) :: String.t()
  def dim(str), do: "\e[2m" <> str <> "\e[22m"

  @doc """
  Applies bold style to text.
  """
  @spec bold(String.t()) :: String.t()
  def bold(str), do: "\e[1m" <> str <> "\e[22m"

  @doc """
  Applies italic style to text.
  """
  @spec italic(String.t()) :: String.t()
  def italic(str), do: "\e[3m" <> str <> "\e[23m"

  @doc """
  Applies underline style to text.
  """
  @spec underline(String.t()) :: String.t()
  def underline(str), do: "\e[4m" <> str <> "\e[24m"

  @doc """
  Applies strikethrough style to text.
  """
  @spec strikethrough(String.t()) :: String.t()
  def strikethrough(str), do: "\e[9m" <> str <> "\e[29m"

  @doc """
  Applies inverse (reverse video) style to text.
  """
  @spec inverse(String.t()) :: String.t()
  def inverse(str), do: "\e[7m" <> str <> "\e[27m"

  @doc """
  Resets all styles.
  """
  @spec reset() :: String.t()
  def reset, do: "\e[0m"

  @doc """
  Checks if a color string is a valid named color.
  """
  @spec named_color?(String.t()) :: boolean()
  def named_color?(color) do
    Map.has_key?(@named_foreground_colors, color)
  end

  @doc """
  Gets all available named colors.
  """
  @spec named_colors() :: [String.t()]
  def named_colors do
    Map.keys(@named_foreground_colors)
  end
end
