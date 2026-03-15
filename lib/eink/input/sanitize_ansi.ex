defmodule Eink.Input.SanitizeAnsi do
  @moduledoc """
  Sanitizes ANSI escape sequences to preserve only SGR (colors/styles) and OSC (hyperlinks).

  Strips ANSI escape sequences that would conflict with Ink's layout while preserving
  SGR sequences (colors, bold, etc. - ending with 'm') and OSC sequences (hyperlinks).

  Based on Ink's sanitize-ansi.ts
  """

  alias Eink.Input.AnsiTokenizer

  @sgr_parameters_regex ~r/^[\d:;]*$/

  @doc """
  Sanitizes text to preserve only SGR and OSC sequences.

  Returns text with only SGR (color/style) and OSC (hyperlink) sequences preserved.
  All other ANSI control sequences are stripped.
  """
  @spec sanitize_ansi(String.t()) :: String.t()
  def sanitize_ansi(text) do
    if not AnsiTokenizer.has_ansi_control_characters?(text) do
      text
    else
      tokens = AnsiTokenizer.tokenize_ansi(text)

      Enum.reduce(tokens, "", fn token, acc ->
        case token.type do
          :text ->
            acc <> token.value

          :osc ->
            acc <> token.value

          :csi ->
            if is_sgr?(token) do
              acc <> token.value
            else
              acc
            end

          _ ->
            acc
        end
      end)
    end
  end

  defp is_sgr?(%{
         type: :csi,
         final_character: "m",
         intermediate_string: "",
         parameter_string: params
       }) do
    Regex.match?(@sgr_parameters_regex, params)
  end

  defp is_sgr?(_), do: false
end
