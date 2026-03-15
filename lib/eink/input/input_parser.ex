defmodule Eink.Input.InputParser do
  @moduledoc """
  Parses terminal input into key events.

  Handles escape sequences, CSI sequences, SS3 sequences, and bracketed paste mode.
  Based on Ink's input-parser.ts
  """

  @escape "\x1B"
  @paste_start "\x1B[200~"
  @paste_end "\x1B[201~"
  @paste_end_length 6

  @type input_event :: String.t() | %{paste: String.t()}
  @type t :: %__MODULE__{pending: String.t()}

  defstruct pending: ""

  @spec new() :: t()
  def new, do: %__MODULE__{pending: ""}

  @spec push(t(), String.t()) :: {t(), [input_event()]}
  def push(%__MODULE__{pending: pending} = parser, chunk) do
    {events, new_pending} = parse_keypresses(pending <> chunk)
    {%__MODULE__{parser | pending: new_pending}, events}
  end

  @spec has_pending_escape?(t()) :: boolean()
  def has_pending_escape?(%__MODULE__{pending: pending}) do
    String.starts_with?(pending, @escape) and
      not String.starts_with?(pending, @paste_start) and
      pending != "\x1B[200"
  end

  @spec flush_pending_escape(t()) :: {t(), String.t() | nil}
  def flush_pending_escape(%__MODULE__{pending: pending} = parser) do
    if String.starts_with?(pending, @escape) do
      {%__MODULE__{parser | pending: ""}, pending}
    else
      {parser, nil}
    end
  end

  @spec reset(t()) :: t()
  def reset(%__MODULE__{}), do: %__MODULE__{pending: ""}

  defp parse_keypresses(input) do
    parse_loop(input, 0, [])
  end

  defp parse_loop(input, index, events) when index >= byte_size(input) do
    {Enum.reverse(events), ""}
  end

  defp parse_loop(input, index, events) do
    escape_index = find_escape(input, index)

    cond do
      escape_index == -1 ->
        text = binary_part(input, index, byte_size(input) - index)
        final_events = split_delete_and_backspace(text, events)
        {Enum.reverse(final_events), ""}

      escape_index > index ->
        text = binary_part(input, index, escape_index - index)
        new_events = split_delete_and_backspace(text, events)
        parse_escape_sequence(input, escape_index, new_events)

      true ->
        parse_escape_sequence(input, index, events)
    end
  end

  defp find_escape(binary, start) do
    find_escape_loop(binary, start, byte_size(binary))
  end

  defp find_escape_loop(_binary, index, size) when index >= size, do: -1

  defp find_escape_loop(binary, index, size) do
    if binary_part(binary, index, 1) == @escape do
      index
    else
      find_escape_loop(binary, index + 1, size)
    end
  end

  defp parse_escape_sequence(input, escape_index, events) do
    case parse_escape(input, escape_index) do
      {:pending, remaining} ->
        {Enum.reverse(events), remaining}

      {:paste, next_index} ->
        handle_paste(input, next_index, events)

      {:ok, sequence, next_index} ->
        parse_loop(input, next_index, [sequence | events])
    end
  end

  defp handle_paste(input, after_start, events) do
    paste_end_index = find_paste_end(input, after_start)

    if paste_end_index == -1 do
      {Enum.reverse(events), binary_part(input, 0, byte_size(input))}
    else
      paste_content = binary_part(input, after_start, paste_end_index - after_start)
      new_events = [%{paste: paste_content} | events]
      next_index = paste_end_index + @paste_end_length
      parse_loop(input, next_index, new_events)
    end
  end

  defp find_paste_end(binary, start) do
    find_paste_end_loop(binary, start, byte_size(binary))
  end

  defp find_paste_end_loop(_binary, index, size) when index + @paste_end_length > size, do: -1

  defp find_paste_end_loop(binary, index, size) do
    if binary_part(binary, index, @paste_end_length) == @paste_end do
      index
    else
      find_paste_end_loop(binary, index + 1, size)
    end
  end

  defp parse_escape(input, escape_index) do
    input_size = byte_size(input)

    if escape_index + 1 >= input_size do
      {:pending, binary_part(input, escape_index, input_size - escape_index)}
    else
      next = binary_part(input, escape_index + 1, 1)

      cond do
        next == @escape ->
          parse_double_escape(input, escape_index)

        next == "[" ->
          case parse_csi_sequence(input, escape_index, 1) do
            {:ok, sequence, next_index} ->
              if sequence == @paste_start do
                {:paste, next_index}
              else
                {:ok, sequence, next_index}
              end

            {:pending, remaining} ->
              {:pending, remaining}

            nil ->
              parse_escaped_codepoint(input, escape_index)
          end

        next == "O" ->
          case parse_ss3_sequence(input, escape_index, 1) do
            {:ok, sequence, next_index} -> {:ok, sequence, next_index}
            {:pending, remaining} -> {:pending, remaining}
            nil -> parse_escaped_codepoint(input, escape_index)
          end

        true ->
          parse_escaped_codepoint(input, escape_index)
      end
    end
  end

  defp parse_double_escape(input, escape_index) do
    input_size = byte_size(input)

    if escape_index + 2 >= input_size do
      {:pending, binary_part(input, escape_index, input_size - escape_index)}
    else
      following = binary_part(input, escape_index + 2, 1)

      cond do
        following == "[" ->
          case parse_csi_sequence(input, escape_index, 2) do
            {:ok, sequence, next_index} -> {:ok, sequence, next_index}
            {:pending, remaining} -> {:pending, remaining}
            nil -> {:ok, binary_part(input, escape_index, 2), escape_index + 2}
          end

        following == "O" ->
          case parse_ss3_sequence(input, escape_index, 2) do
            {:ok, sequence, next_index} -> {:ok, sequence, next_index}
            {:pending, remaining} -> {:pending, remaining}
            nil -> {:ok, binary_part(input, escape_index, 2), escape_index + 2}
          end

        true ->
          {:ok, binary_part(input, escape_index, 2), escape_index + 2}
      end
    end
  end

  defp parse_csi_sequence(input, start_index, prefix_length) do
    csi_payload_start = start_index + prefix_length + 1
    index = csi_payload_start

    parse_csi_loop(input, start_index, index, csi_payload_start)
  end

  defp parse_csi_loop(input, start_index, index, _csi_payload_start)
       when index >= byte_size(input) do
    {:pending, binary_part(input, start_index, byte_size(input) - start_index)}
  end

  defp parse_csi_loop(input, start_index, index, csi_payload_start) do
    byte = :binary.at(input, index)

    cond do
      csi_parameter_byte?(byte) or csi_intermediate_byte?(byte) ->
        parse_csi_loop(input, start_index, index + 1, csi_payload_start)

      byte == 0x5B and index == csi_payload_start ->
        parse_csi_loop(input, start_index, index + 1, csi_payload_start)

      csi_final_byte?(byte) ->
        {:ok, binary_part(input, start_index, index + 1 - start_index), index + 1}

      true ->
        nil
    end
  end

  defp parse_ss3_sequence(input, start_index, prefix_length) do
    next_index = start_index + prefix_length + 2
    input_size = byte_size(input)

    cond do
      start_index + prefix_length + 1 >= input_size ->
        {:pending, binary_part(input, start_index, input_size - start_index)}

      next_index > input_size ->
        {:pending, binary_part(input, start_index, input_size - start_index)}

      true ->
        final_byte = :binary.at(input, next_index - 1)

        if csi_final_byte?(final_byte) do
          {:ok, binary_part(input, start_index, next_index - start_index), next_index}
        else
          nil
        end
    end
  end

  defp parse_escaped_codepoint(input, escape_index) do
    input_size = byte_size(input)

    if escape_index + 1 >= input_size do
      {:pending, binary_part(input, escape_index, input_size - escape_index)}
    else
      rest = binary_part(input, escape_index + 1, input_size - escape_index - 1)

      case String.codepoints(rest) do
        [] ->
          {:pending, binary_part(input, escape_index, input_size - escape_index)}

        [first | _] ->
          codepoint_byte_size = byte_size(first)
          next_index = escape_index + 1 + codepoint_byte_size

          if next_index > input_size do
            {:pending, binary_part(input, escape_index, input_size - escape_index)}
          else
            {:ok, binary_part(input, escape_index, next_index - escape_index), next_index}
          end
      end
    end
  end

  defp csi_parameter_byte?(byte), do: byte >= 0x30 and byte <= 0x3F
  defp csi_intermediate_byte?(byte), do: byte >= 0x20 and byte <= 0x2F
  defp csi_final_byte?(byte), do: byte >= 0x40 and byte <= 0x7E

  defp split_delete_and_backspace(text, events) do
    split_delete_loop(String.codepoints(text), 0, [], events)
  end

  defp split_delete_loop([], _index, current_segment, events) do
    if current_segment == [] do
      events
    else
      [Enum.reverse(current_segment) |> Enum.join("") | events]
    end
  end

  defp split_delete_loop(["\x7F" | rest], _index, current_segment, events) do
    new_events =
      if current_segment == [] do
        events
      else
        [Enum.reverse(current_segment) |> Enum.join("") | events]
      end

    split_delete_loop(rest, 0, [], ["\x7F" | new_events])
  end

  defp split_delete_loop(["\x08" | rest], _index, current_segment, events) do
    new_events =
      if current_segment == [] do
        events
      else
        [Enum.reverse(current_segment) |> Enum.join("") | events]
      end

    split_delete_loop(rest, 0, [], ["\x08" | new_events])
  end

  defp split_delete_loop([char | rest], index, current_segment, events) do
    split_delete_loop(rest, index + 1, [char | current_segment], events)
  end
end
