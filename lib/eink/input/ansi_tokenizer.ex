defmodule Eink.Input.AnsiTokenizer do
  @moduledoc """
  Tokenizes ANSI escape sequences from terminal input.

  Parses text containing ANSI control sequences and produces a list of tokens
  representing: plain text, CSI sequences, escape sequences, control strings,
  and various C1 control characters.

  Based on Ink's ansi-tokenizer.ts
  """

  @bell_character "\x07"
  @escape_character "\x1B"
  @string_terminminator_character "\x9C"
  @csi_character "\x9B"
  @osc_character "\x9D"
  @dcs_character "\x90"
  @pm_character "\x9E"
  @apc_character "\x9F"
  @sos_character "\x98"

  @type control_string_type :: :osc | :dcs | :pm | :apc | :sos

  @type csi_token :: %{
          type: :csi,
          value: String.t(),
          parameter_string: String.t(),
          intermediate_string: String.t(),
          final_character: String.t()
        }

  @type esc_token :: %{
          type: :esc,
          value: String.t(),
          intermediate_string: String.t(),
          final_character: String.t()
        }

  @type control_string_token :: %{
          type: control_string_type(),
          value: String.t()
        }

  @type text_token :: %{type: :text, value: String.t()}
  @type st_token :: %{type: :st, value: String.t()}
  @type c1_token :: %{type: :c1, value: String.t()}
  @type invalid_token :: %{type: :invalid, value: String.t()}

  @type ansi_token ::
          text_token()
          | csi_token()
          | esc_token()
          | control_string_token()
          | st_token()
          | c1_token()
          | invalid_token()

  # CSI parameter characters: 0x30-0x3F (0-9:;<=>?)
  defp is_csi_parameter_character(<<codepoint::utf8>>)
       when codepoint >= 0x30 and codepoint <= 0x3F, do: true

  defp is_csi_parameter_character(_), do: false

  # CSI intermediate characters: 0x20-0x2F (space to /)
  defp is_csi_intermediate_character(<<codepoint::utf8>>)
       when codepoint >= 0x20 and codepoint <= 0x2F, do: true

  defp is_csi_intermediate_character(_), do: false

  # CSI final characters: 0x40-0x7E (@-~)
  defp is_csi_final_character(<<codepoint::utf8>>) when codepoint >= 0x40 and codepoint <= 0x7E,
    do: true

  defp is_csi_final_character(_), do: false

  # Escape intermediate characters: 0x20-0x2F
  defp is_escape_intermediate_character(<<codepoint::utf8>>)
       when codepoint >= 0x20 and codepoint <= 0x2F, do: true

  defp is_escape_intermediate_character(_), do: false

  # Escape final characters: 0x30-0x7E
  defp is_escape_final_character(<<codepoint::utf8>>)
       when codepoint >= 0x30 and codepoint <= 0x7E, do: true

  defp is_escape_final_character(_), do: false

  # C1 control characters: 0x80-0x9F
  defp is_c1_control_character(<<byte>>) when byte >= 0x80 and byte <= 0x9F,
    do: true

  defp is_c1_control_character(_), do: false

  @doc """
  Checks if text contains ANSI control characters.
  """
  @spec has_ansi_control_characters?(String.t()) :: boolean()
  def has_ansi_control_characters?(text) do
    String.contains?(text, @escape_character) ||
      has_c1_character?(text)
  end

  defp has_c1_character?(<<>>) do
    false
  end

  defp has_c1_character?(<<byte, _rest::binary>>) when byte >= 0x80 and byte <= 0x9F do
    true
  end

  defp has_c1_character?(<<_byte, rest::binary>>) do
    has_c1_character?(rest)
  end

  @doc """
  Tokenizes ANSI escape sequences from text.
  """
  @spec tokenize_ansi(String.t()) :: [ansi_token()]
  def tokenize_ansi(text) do
    if not has_ansi_control_characters?(text) do
      [%{type: :text, value: text}]
    else
      tokenize_loop(text, 0, 0, [])
    end
  end

  defp tokenize_loop(text, index, text_start_index, tokens) when index >= byte_size(text) do
    if text_start_index < byte_size(text) do
      Enum.reverse([
        %{
          type: :text,
          value: binary_part(text, text_start_index, byte_size(text) - text_start_index)
        }
        | tokens
      ])
    else
      Enum.reverse(tokens)
    end
  end

  defp tokenize_loop(text, index, text_start_index, tokens) do
    character = binary_part(text, index, 1)

    cond do
      character == @escape_character ->
        handle_escape(text, index, text_start_index, tokens)

      character == @csi_character ->
        handle_c1_csi(text, index, text_start_index, tokens)

      c1_control = get_control_string_from_c1_introducer(character) ->
        handle_c1_control_string(text, index, text_start_index, tokens, c1_control)

      character == @string_terminminator_character ->
        handle_string_terminator(text, index, text_start_index, tokens)

      is_c1_control_character(character) ->
        handle_c1_control(text, index, text_start_index, tokens)

      true ->
        tokenize_loop(text, index + 1, text_start_index, tokens)
    end
  end

  defp handle_escape(text, index, text_start_index, tokens) do
    following_index = index + 1

    if following_index >= byte_size(text) do
      malformed_from_index(text, text_start_index, index, tokens)
    else
      following_character = binary_part(text, following_index, 1)

      cond do
        following_character == "[" ->
          handle_escape_csi(text, index, text_start_index, tokens)

        control_string = get_control_string_from_escape_introducer(following_character) ->
          handle_escape_control_string(text, index, text_start_index, tokens, control_string)

        is_escape_intermediate_character(following_character) ->
          handle_escape_sequence(text, index, text_start_index, tokens)

        true ->
          # Check for escape final character
          if is_escape_final_character(following_character) do
            tokens = add_text_token_if_needed(text, text_start_index, index, tokens)

            token = %{
              type: :esc,
              value: binary_part(text, index, 2),
              intermediate_string: "",
              final_character: following_character
            }

            tokenize_loop(text, index + 2, index + 2, [token | tokens])
          else
            # Ignore lone ESC and continue
            tokens = add_text_token_if_needed(text, text_start_index, index, tokens)
            tokenize_loop(text, index + 1, index + 1, tokens)
          end
      end
    end
  end

  defp handle_escape_csi(text, index, text_start_index, tokens) do
    case read_csi_sequence(text, index + 2) do
      nil ->
        malformed_from_index(text, text_start_index, index, tokens)

      {:ok, csi} ->
        tokens = add_text_token_if_needed(text, text_start_index, index, tokens)

        token = %{
          type: :csi,
          value: binary_part(text, index, csi.end_index - index),
          parameter_string: csi.parameter_string,
          intermediate_string: csi.intermediate_string,
          final_character: csi.final_character
        }

        tokenize_loop(text, csi.end_index, csi.end_index, [token | tokens])
    end
  end

  defp handle_escape_control_string(text, index, text_start_index, tokens, control_string) do
    case find_control_string_terminator_index(
           text,
           index + 2,
           control_string.allow_bell_terminator
         ) do
      nil ->
        malformed_from_index(text, text_start_index, index, tokens)

      terminator_index ->
        tokens = add_text_token_if_needed(text, text_start_index, index, tokens)

        token = %{
          type: control_string.type,
          value: binary_part(text, index, terminator_index - index)
        }

        tokenize_loop(text, terminator_index, terminator_index, [token | tokens])
    end
  end

  defp handle_escape_sequence(text, index, text_start_index, tokens) do
    case read_escape_sequence(text, index + 1) do
      nil ->
        malformed_from_index(text, text_start_index, index, tokens)

      {:ok, esc} ->
        tokens = add_text_token_if_needed(text, text_start_index, index, tokens)

        token = %{
          type: :esc,
          value: binary_part(text, index, esc.end_index - index),
          intermediate_string: esc.intermediate_string,
          final_character: esc.final_character
        }

        tokenize_loop(text, esc.end_index, esc.end_index, [token | tokens])
    end
  end

  defp handle_c1_csi(text, index, text_start_index, tokens) do
    case read_csi_sequence(text, index + 1) do
      nil ->
        malformed_from_index(text, text_start_index, index, tokens)

      {:ok, csi} ->
        tokens = add_text_token_if_needed(text, text_start_index, index, tokens)

        token = %{
          type: :csi,
          value: binary_part(text, index, csi.end_index - index),
          parameter_string: csi.parameter_string,
          intermediate_string: csi.intermediate_string,
          final_character: csi.final_character
        }

        tokenize_loop(text, csi.end_index, csi.end_index, [token | tokens])
    end
  end

  defp handle_c1_control_string(text, index, text_start_index, tokens, control_string) do
    case find_control_string_terminator_index(
           text,
           index + 1,
           control_string.allow_bell_terminator
         ) do
      nil ->
        malformed_from_index(text, text_start_index, index, tokens)

      terminator_index ->
        tokens = add_text_token_if_needed(text, text_start_index, index, tokens)

        token = %{
          type: control_string.type,
          value: binary_part(text, index, terminator_index - index)
        }

        tokenize_loop(text, terminator_index, terminator_index, [token | tokens])
    end
  end

  defp handle_string_terminator(text, index, text_start_index, tokens) do
    tokens = add_text_token_if_needed(text, text_start_index, index, tokens)
    token = %{type: :st, value: @string_terminminator_character}
    tokenize_loop(text, index + 1, index + 1, [token | tokens])
  end

  defp handle_c1_control(text, index, text_start_index, tokens) do
    tokens = add_text_token_if_needed(text, text_start_index, index, tokens)
    character = binary_part(text, index, 1)
    token = %{type: :c1, value: character}
    tokenize_loop(text, index + 1, index + 1, [token | tokens])
  end

  defp add_text_token_if_needed(text, text_start_index, current_index, tokens) do
    if current_index > text_start_index do
      [
        %{
          type: :text,
          value: binary_part(text, text_start_index, current_index - text_start_index)
        }
        | tokens
      ]
    else
      tokens
    end
  end

  defp malformed_from_index(text, text_start_index, from_index, tokens) do
    tokens = add_text_token_if_needed(text, text_start_index, from_index, tokens)

    tokens = [
      %{type: :invalid, value: binary_part(text, from_index, byte_size(text) - from_index)}
      | tokens
    ]

    Enum.reverse(tokens)
  end

  defp read_csi_sequence(text, start_index) do
    {params, index} = read_csi_parameters(text, start_index)
    {intermediates, index} = read_csi_intermediates(text, index)

    if index < byte_size(text) do
      final = binary_part(text, index, 1)

      if is_csi_final_character(final) do
        {:ok,
         %{
           end_index: index + 1,
           parameter_string: params,
           intermediate_string: intermediates,
           final_character: final
         }}
      else
        nil
      end
    else
      nil
    end
  end

  defp read_csi_parameters(text, index), do: read_csi_parameters_loop(text, index, "")
  defp read_csi_parameters_loop(text, index, acc) when index >= byte_size(text), do: {acc, index}

  defp read_csi_parameters_loop(text, index, acc) do
    char = binary_part(text, index, 1)

    if is_csi_parameter_character(char) do
      read_csi_parameters_loop(text, index + 1, acc <> char)
    else
      {acc, index}
    end
  end

  defp read_csi_intermediates(text, index), do: read_csi_intermediates_loop(text, index, "")

  defp read_csi_intermediates_loop(text, index, acc) when index >= byte_size(text),
    do: {acc, index}

  defp read_csi_intermediates_loop(text, index, acc) do
    char = binary_part(text, index, 1)

    if is_csi_intermediate_character(char) do
      read_csi_intermediates_loop(text, index + 1, acc <> char)
    else
      {acc, index}
    end
  end

  defp read_escape_sequence(text, start_index) do
    {intermediates, index} = read_escape_intermediates(text, start_index)

    if index < byte_size(text) do
      final = binary_part(text, index, 1)

      if is_escape_final_character(final) do
        {:ok,
         %{
           end_index: index + 1,
           intermediate_string: intermediates,
           final_character: final
         }}
      else
        nil
      end
    else
      nil
    end
  end

  defp read_escape_intermediates(text, index), do: read_escape_intermediates_loop(text, index, "")

  defp read_escape_intermediates_loop(text, index, acc) when index >= byte_size(text),
    do: {acc, index}

  defp read_escape_intermediates_loop(text, index, acc) do
    char = binary_part(text, index, 1)

    if is_escape_intermediate_character(char) do
      read_escape_intermediates_loop(text, index + 1, acc <> char)
    else
      {acc, index}
    end
  end

  defp find_control_string_terminator_index(text, start_index, allow_bell) do
    find_terminator_loop(text, start_index, allow_bell)
  end

  defp find_terminator_loop(text, index, _allow_bell) when index >= byte_size(text), do: nil

  defp find_terminator_loop(text, index, allow_bell) do
    char = binary_part(text, index, 1)

    cond do
      allow_bell and char == @bell_character ->
        index + 1

      char == @string_terminminator_character ->
        index + 1

      char == @escape_character ->
        following_index = index + 1

        if following_index < byte_size(text) do
          following = binary_part(text, following_index, 1)

          cond do
            following == @escape_character ->
              find_terminator_loop(text, following_index + 1, allow_bell)

            following == "\\" ->
              following_index + 1

            true ->
              find_terminator_loop(text, following_index, allow_bell)
          end
        else
          find_terminator_loop(text, following_index, allow_bell)
        end

      true ->
        find_terminator_loop(text, index + 1, allow_bell)
    end
  end

  # Control string introducers from ESC + character
  defp get_control_string_from_escape_introducer("]"),
    do: %{type: :osc, allow_bell_terminator: true}

  defp get_control_string_from_escape_introducer("P"),
    do: %{type: :dcs, allow_bell_terminator: false}

  defp get_control_string_from_escape_introducer("^"),
    do: %{type: :pm, allow_bell_terminator: false}

  defp get_control_string_from_escape_introducer("_"),
    do: %{type: :apc, allow_bell_terminator: false}

  defp get_control_string_from_escape_introducer("X"),
    do: %{type: :sos, allow_bell_terminator: false}

  defp get_control_string_from_escape_introducer(_), do: nil

  # Control string introducers from C1 characters
  defp get_control_string_from_c1_introducer(@osc_character),
    do: %{type: :osc, allow_bell_terminator: true}

  defp get_control_string_from_c1_introducer(@dcs_character),
    do: %{type: :dcs, allow_bell_terminator: false}

  defp get_control_string_from_c1_introducer(@pm_character),
    do: %{type: :pm, allow_bell_terminator: false}

  defp get_control_string_from_c1_introducer(@apc_character),
    do: %{type: :apc, allow_bell_terminator: false}

  defp get_control_string_from_c1_introducer(@sos_character),
    do: %{type: :sos, allow_bell_terminator: false}

  defp get_control_string_from_c1_introducer(_), do: nil
end
