defmodule Eink.Input.KittyKeyboard do
  @moduledoc """
  Kitty keyboard protocol support.

  Handles parsing of CSI u sequences for enhanced keyboard input.
  Based on Ink's kitty-keyboard.ts and parse-keypress.ts
  """

  @kitty_flags %{
    disambiguate_escape_codes: 1,
    report_event_types: 2,
    report_alternate_keys: 4,
    report_all_keys_as_escape_codes: 8,
    report_associated_text: 16
  }

  @kitty_modifiers %{
    shift: 1,
    alt: 2,
    ctrl: 4,
    super: 8,
    hyper: 16,
    meta: 32,
    caps_lock: 64,
    num_lock: 128
  }

  @type kitty_flag_name :: atom()
  @type kitty_modifier_name :: atom()

  @type key_info :: %{
          name: String.t(),
          ctrl: boolean(),
          shift: boolean(),
          meta: boolean(),
          option: boolean(),
          super: boolean(),
          hyper: boolean(),
          caps_lock: boolean(),
          num_lock: boolean(),
          sequence: String.t(),
          raw: String.t() | nil,
          event_type: :press | :repeat | :release | nil,
          is_kitty_protocol: boolean(),
          is_printable: boolean(),
          text: String.t() | nil
        }

  @kitty_codepoint_names %{
    27 => "escape",
    9 => "tab",
    127 => "delete",
    8 => "backspace",
    57358 => "capslock",
    57359 => "scrolllock",
    57360 => "numlock",
    57361 => "printscreen",
    57362 => "pause",
    57363 => "menu",
    57376 => "f13",
    57377 => "f14",
    57378 => "f15",
    57379 => "f16",
    57380 => "f17",
    57381 => "f18",
    57382 => "f19",
    57383 => "f20",
    57384 => "f21",
    57385 => "f22",
    57386 => "f23",
    57387 => "f24",
    57388 => "f25",
    57389 => "f26",
    57390 => "f27",
    57391 => "f28",
    57392 => "f29",
    57393 => "f30",
    57394 => "f31",
    57395 => "f32",
    57396 => "f33",
    57397 => "f34",
    57398 => "f35",
    57399 => "kp0",
    57400 => "kp1",
    57401 => "kp2",
    57402 => "kp3",
    57403 => "kp4",
    57404 => "kp5",
    57405 => "kp6",
    57406 => "kp7",
    57407 => "kp8",
    57408 => "kp9",
    57409 => "kpdecimal",
    57410 => "kpdivide",
    57411 => "kpmultiply",
    57412 => "kpsubtract",
    57413 => "kpadd",
    57414 => "kpenter",
    57415 => "kpequal",
    57416 => "kpseparator",
    57417 => "kpleft",
    57418 => "kpright",
    57419 => "kpup",
    57420 => "kpdown",
    57421 => "kppageup",
    57422 => "kppagedown",
    57423 => "kphome",
    57424 => "kpend",
    57425 => "kpinsert",
    57426 => "kpdelete",
    57427 => "kpbegin",
    57428 => "mediaplay",
    57429 => "mediapause",
    57430 => "mediaplaypause",
    57431 => "mediareverse",
    57432 => "mediastop",
    57433 => "mediafastforward",
    57434 => "mediarewind",
    57435 => "mediatracknext",
    57436 => "mediatrackprevious",
    57437 => "mediarecord",
    57438 => "lowervolume",
    57439 => "raisevolume",
    57440 => "mutevolume",
    57441 => "leftshift",
    57442 => "leftcontrol",
    57443 => "leftalt",
    57444 => "leftsuper",
    57445 => "lefthyper",
    57446 => "leftmeta",
    57447 => "rightshift",
    57448 => "rightcontrol",
    57449 => "rightalt",
    57450 => "rightsuper",
    57451 => "righthyper",
    57452 => "rightmeta",
    57453 => "isoLevel3Shift",
    57454 => "isoLevel5Shift"
  }

  @kitty_special_letter_keys %{
    "A" => "up",
    "B" => "down",
    "C" => "right",
    "D" => "left",
    "E" => "clear",
    "F" => "end",
    "H" => "home",
    "P" => "f1",
    "Q" => "f2",
    "R" => "f3",
    "S" => "f4"
  }

  @kitty_special_number_keys %{
    2 => "insert",
    3 => "delete",
    5 => "pageup",
    6 => "pagedown",
    7 => "home",
    8 => "end",
    11 => "f1",
    12 => "f2",
    13 => "f3",
    14 => "f4",
    15 => "f5",
    17 => "f6",
    18 => "f7",
    19 => "f8",
    20 => "f9",
    21 => "f10",
    23 => "f11",
    24 => "f12"
  }

  @kitty_key_regex ~r/^\x1b\[(\d+)(?:;(\d+)(?::(\d+))?(?:;([\d:]+))?)?u$/
  @kitty_special_key_regex ~r/^\x1b\[(\d+);(\d+):(\d+)([A-Za-z~])$/

  @doc """
  Returns the kitty keyboard protocol flags.
  """
  @spec flags() :: %{atom() => non_neg_integer()}
  def flags, do: @kitty_flags

  @doc """
  Returns the kitty keyboard modifier bits.
  """
  @spec modifiers() :: %{atom() => non_neg_integer()}
  def modifiers, do: @kitty_modifiers

  @doc """
  Converts a list of flag names to the corresponding bitmask value.
  """
  @spec resolve_flags([kitty_flag_name()]) :: non_neg_integer()
  def resolve_flags(flag_names) do
    Enum.reduce(flag_names, 0, fn flag_name, acc ->
      case Map.get(@kitty_flags, flag_name) do
        nil -> acc
        value -> Bitwise.bor(acc, value)
      end
    end)
  end

  @doc """
  Parses a kitty keyboard protocol sequence into key info.
  Returns nil if the sequence is not a valid kitty protocol sequence.
  """
  @spec parse(String.t()) :: key_info() | nil
  def parse(sequence) do
    case parse_kitty_keypress(sequence) do
      nil -> parse_kitty_special_key(sequence)
      result -> result
    end
  end

  @doc """
  Checks if a codepoint is a valid Unicode codepoint (excluding surrogates).
  """
  @spec valid_codepoint?(non_neg_integer()) :: boolean()
  def valid_codepoint?(codepoint) do
    codepoint >= 0 and codepoint <= 0x10FFFF and
      not (codepoint >= 0xD800 and codepoint <= 0xDFFF)
  end

  @doc """
  Safely converts a codepoint to a string, returning "?" for invalid codepoints.
  """
  @spec safe_from_codepoint(non_neg_integer()) :: String.t()
  def safe_from_codepoint(codepoint) do
    if valid_codepoint?(codepoint) do
      <<codepoint::utf8>>
    else
      "?"
    end
  end

  defp parse_kitty_keypress(sequence) do
    case Regex.run(@kitty_key_regex, sequence) do
      nil ->
        nil

      [_full, codepoint_str, modifiers_str, event_type_str, text_field] ->
        codepoint = String.to_integer(codepoint_str)
        modifiers = parse_modifiers(modifiers_str)
        event_type = parse_event_type(event_type_str)

        if not valid_codepoint?(codepoint) do
          build_empty_keypress(sequence)
        else
          text = parse_text_field(text_field)
          {name, is_printable} = resolve_key_name(codepoint)
          text = resolve_text(codepoint, text, is_printable)

          build_keypress(sequence, name, modifiers, event_type, is_printable, text)
        end

      [_full, codepoint_str, modifiers_str, event_type_str] ->
        codepoint = String.to_integer(codepoint_str)
        modifiers = parse_modifiers(modifiers_str)
        event_type = parse_event_type(event_type_str)

        if not valid_codepoint?(codepoint) do
          build_empty_keypress(sequence)
        else
          {name, is_printable} = resolve_key_name(codepoint)
          text = resolve_text(codepoint, nil, is_printable)

          build_keypress(sequence, name, modifiers, event_type, is_printable, text)
        end

      [_full, codepoint_str, modifiers_str] ->
        codepoint = String.to_integer(codepoint_str)
        modifiers = parse_modifiers(modifiers_str)

        if not valid_codepoint?(codepoint) do
          build_empty_keypress(sequence)
        else
          {name, is_printable} = resolve_key_name(codepoint)
          text = resolve_text(codepoint, nil, is_printable)

          build_keypress(sequence, name, modifiers, :press, is_printable, text)
        end

      [_full, codepoint_str] ->
        codepoint = String.to_integer(codepoint_str)

        if not valid_codepoint?(codepoint) do
          build_empty_keypress(sequence)
        else
          {name, is_printable} = resolve_key_name(codepoint)
          text = resolve_text(codepoint, nil, is_printable)

          build_keypress(sequence, name, 0, :press, is_printable, text)
        end
    end
  end

  defp parse_modifiers(nil), do: 0
  defp parse_modifiers(""), do: 0

  defp parse_modifiers(mod_str) do
    case Integer.parse(mod_str) do
      {value, _} -> max(0, value - 1)
      :error -> 0
    end
  end

  defp parse_event_type(nil), do: :press
  defp parse_event_type(""), do: :press

  defp parse_event_type(type_str) do
    case Integer.parse(type_str) do
      {3, _} -> :release
      {2, _} -> :repeat
      _ -> :press
    end
  end

  defp parse_text_field(nil), do: nil
  defp parse_text_field(""), do: nil

  defp parse_text_field(text_field) do
    text_field
    |> String.split(":")
    |> Enum.map(&String.to_integer/1)
    |> Enum.map(&safe_from_codepoint/1)
    |> Enum.join("")
  end

  defp resolve_key_name(codepoint) when codepoint == 32, do: {"space", true}
  defp resolve_key_name(codepoint) when codepoint == 13, do: {"return", true}

  defp resolve_key_name(codepoint) do
    case Map.get(@kitty_codepoint_names, codepoint) do
      nil when codepoint >= 1 and codepoint <= 26 ->
        name = <<codepoint + 96::utf8>>
        {name, false}

      nil ->
        name = safe_from_codepoint(codepoint) |> String.downcase()
        {name, true}

      name ->
        {name, false}
    end
  end

  defp resolve_text(codepoint, nil, true) do
    safe_from_codepoint(codepoint)
  end

  defp resolve_text(_codepoint, text, _is_printable), do: text

  defp build_keypress(sequence, name, modifiers, event_type, is_printable, text) do
    %{
      name: name,
      ctrl: bit_set?(modifiers, @kitty_modifiers.ctrl),
      shift: bit_set?(modifiers, @kitty_modifiers.shift),
      meta: bit_set?(modifiers, @kitty_modifiers.meta),
      option: bit_set?(modifiers, @kitty_modifiers.alt),
      super: bit_set?(modifiers, @kitty_modifiers.super),
      hyper: bit_set?(modifiers, @kitty_modifiers.hyper),
      caps_lock: bit_set?(modifiers, @kitty_modifiers.caps_lock),
      num_lock: bit_set?(modifiers, @kitty_modifiers.num_lock),
      sequence: sequence,
      raw: sequence,
      event_type: event_type,
      is_kitty_protocol: true,
      is_printable: is_printable,
      text: text
    }
  end

  defp build_empty_keypress(sequence) do
    %{
      name: "",
      ctrl: false,
      shift: false,
      meta: false,
      option: false,
      super: false,
      hyper: false,
      caps_lock: false,
      num_lock: false,
      sequence: sequence,
      raw: sequence,
      event_type: nil,
      is_kitty_protocol: true,
      is_printable: false,
      text: nil
    }
  end

  defp bit_set?(value, bit), do: Bitwise.band(value, bit) != 0

  defp parse_kitty_special_key(sequence) do
    case Regex.run(@kitty_special_key_regex, sequence) do
      nil ->
        nil

      [_, number_str, modifier_str, event_type_str, terminator] ->
        number = String.to_integer(number_str)
        modifiers = max(0, String.to_integer(modifier_str) - 1)
        event_type = parse_event_type(event_type_str)

        name =
          if terminator == "~" do
            Map.get(@kitty_special_number_keys, number)
          else
            Map.get(@kitty_special_letter_keys, terminator)
          end

        case name do
          nil -> nil
          name -> build_special_keypress(sequence, name, modifiers, event_type)
        end
    end
  end

  defp build_special_keypress(sequence, name, modifiers, event_type) do
    %{
      name: name,
      ctrl: bit_set?(modifiers, @kitty_modifiers.ctrl),
      shift: bit_set?(modifiers, @kitty_modifiers.shift),
      meta: bit_set?(modifiers, @kitty_modifiers.meta),
      option: bit_set?(modifiers, @kitty_modifiers.alt),
      super: bit_set?(modifiers, @kitty_modifiers.super),
      hyper: bit_set?(modifiers, @kitty_modifiers.hyper),
      caps_lock: bit_set?(modifiers, @kitty_modifiers.caps_lock),
      num_lock: bit_set?(modifiers, @kitty_modifiers.num_lock),
      sequence: sequence,
      raw: sequence,
      event_type: event_type,
      is_kitty_protocol: true,
      is_printable: false,
      text: nil
    }
  end

  @doc """
  Checks if a sequence matches the kitty keyboard protocol pattern.
  """
  @spec kitty_sequence?(String.t()) :: boolean()
  def kitty_sequence?(sequence) do
    Regex.match?(@kitty_key_regex, sequence) or
      Regex.match?(@kitty_special_key_regex, sequence)
  end

  @doc """
  Returns the enable sequence for kitty keyboard protocol.
  """
  @spec enable_sequence([kitty_flag_name()]) :: String.t()
  def enable_sequence(flag_names \\ [:disambiguate_escape_codes]) do
    flags = resolve_flags(flag_names)
    "\x1B[>#{flags}u"
  end

  @doc """
  Returns the disable sequence for kitty keyboard protocol.
  """
  @spec disable_sequence() :: String.t()
  def disable_sequence do
    "\x1B[>0u"
  end
end
