defmodule Eink.Input.KittyKeyboardTest do
  use ExUnit.Case, async: true

  alias Eink.Input.KittyKeyboard

  describe "key parsing" do
    test "simple character" do
      result = KittyKeyboard.parse("\x1B[97u")
      assert result.name == "a"
      assert result.ctrl == false
      assert result.shift == false
      assert result.meta == false
      assert result.is_kitty_protocol == true
    end

    test "uppercase character with shift modifier" do
      result = KittyKeyboard.parse("\x1B[65;2u")
      assert result.name == "a"
      assert result.shift == true
    end

    test "ctrl modifier" do
      result = KittyKeyboard.parse("\x1B[97;5u")
      assert result.name == "a"
      assert result.ctrl == true
    end

    test "alt/option modifier" do
      result = KittyKeyboard.parse("\x1B[97;3u")
      assert result.name == "a"
      assert result.option == true
    end

    test "super modifier" do
      result = KittyKeyboard.parse("\x1B[97;9u")
      assert result.name == "a"
      assert result.super == true
    end

    test "hyper modifier" do
      result = KittyKeyboard.parse("\x1B[97;17u")
      assert result.name == "a"
      assert result.hyper == true
    end

    test "meta modifier" do
      result = KittyKeyboard.parse("\x1B[97;33u")
      assert result.name == "a"
      assert result.meta == true
    end

    test "caps lock" do
      result = KittyKeyboard.parse("\x1B[97;65u")
      assert result.name == "a"
      assert result.caps_lock == true
    end

    test "num lock" do
      result = KittyKeyboard.parse("\x1B[97;129u")
      assert result.name == "a"
      assert result.num_lock == true
    end

    test "combined modifiers ctrl+shift" do
      result = KittyKeyboard.parse("\x1B[97;6u")
      assert result.name == "a"
      assert result.ctrl == true
      assert result.shift == true
    end

    test "combined modifiers super+ctrl" do
      result = KittyKeyboard.parse("\x1B[97;13u")
      assert result.name == "a"
      assert result.super == true
      assert result.ctrl == true
    end

    test "escape key" do
      result = KittyKeyboard.parse("\x1B[27u")
      assert result.name == "escape"
      assert result.is_printable == false
    end

    test "return/enter key" do
      result = KittyKeyboard.parse("\x1B[13u")
      assert result.name == "return"
      assert result.is_printable == true
      assert result.text == "\r"
    end

    test "tab key" do
      result = KittyKeyboard.parse("\x1B[9u")
      assert result.name == "tab"
      assert result.is_printable == false
    end

    test "backspace key" do
      result = KittyKeyboard.parse("\x1B[8u")
      assert result.name == "backspace"
      assert result.is_printable == false
    end

    test "delete key" do
      result = KittyKeyboard.parse("\x1B[127u")
      assert result.name == "delete"
      assert result.is_printable == false
    end

    test "space key" do
      result = KittyKeyboard.parse("\x1B[32u")
      assert result.name == "space"
      assert result.is_printable == true
      assert result.text == " "
    end

    test "number keys" do
      result = KittyKeyboard.parse("\x1B[49u")
      assert result.name == "1"
      assert result.is_printable == true
    end

    test "special character" do
      result = KittyKeyboard.parse("\x1B[64u")
      assert result.name == "@"
      assert result.is_printable == true
    end

    test "ctrl+letter produces codepoint 1-26" do
      result = KittyKeyboard.parse("\x1B[1u")
      assert result.name == "a"
      assert result.ctrl == false

      result = KittyKeyboard.parse("\x1B[3u")
      assert result.name == "c"
    end

    test "preserves sequence and raw" do
      result = KittyKeyboard.parse("\x1B[97u")
      assert result.sequence == "\x1B[97u"
      assert result.raw == "\x1B[97u"
    end

    test "text-as-codepoints field" do
      result = KittyKeyboard.parse("\x1B[97;1:1;97:98u")
      assert result.text == "ab"
    end

    test "text-as-codepoints with multiple codepoints" do
      result = KittyKeyboard.parse("\x1B[97;1:1;97:98:99u")
      assert result.text == "abc"
    end

    test "supplementary unicode codepoint" do
      result = KittyKeyboard.parse("\x1B[128512u")
      assert result.name == "😀"
      assert result.is_printable == true
    end

    test "text-as-codepoints with supplementary unicode" do
      result = KittyKeyboard.parse("\x1B[97;1:1;128512u")
      assert result.text == "😀"
    end

    test "text defaults to character from codepoint" do
      result = KittyKeyboard.parse("\x1B[97u")
      assert result.text == "a"
    end
  end

  describe "event types" do
    test "press event" do
      result = KittyKeyboard.parse("\x1B[97;1:1u")
      assert result.event_type == :press
    end

    test "repeat event" do
      result = KittyKeyboard.parse("\x1B[97;1:2u")
      assert result.event_type == :repeat
    end

    test "release event" do
      result = KittyKeyboard.parse("\x1B[97;1:3u")
      assert result.event_type == :release
    end
  end

  describe "arrow and special keys" do
    test "arrow keys with event type" do
      result = KittyKeyboard.parse("\x1B[1;1:1A")
      assert result.name == "up"
      assert result.event_type == :press

      result = KittyKeyboard.parse("\x1B[1;1:1B")
      assert result.name == "down"

      result = KittyKeyboard.parse("\x1B[1;1:1C")
      assert result.name == "right"

      result = KittyKeyboard.parse("\x1B[1;1:1D")
      assert result.name == "left"
    end

    test "arrow keys with modifiers" do
      result = KittyKeyboard.parse("\x1B[1;5:1A")
      assert result.name == "up"
      assert result.ctrl == true
    end

    test "home and end keys" do
      result = KittyKeyboard.parse("\x1B[1;1:1H")
      assert result.name == "home"

      result = KittyKeyboard.parse("\x1B[1;1:1F")
      assert result.name == "end"
    end

    test "tilde-terminated special keys" do
      result = KittyKeyboard.parse("\x1B[3;1:1~")
      assert result.name == "delete"

      result = KittyKeyboard.parse("\x1B[5;1:1~")
      assert result.name == "pageup"

      result = KittyKeyboard.parse("\x1B[6;1:1~")
      assert result.name == "pagedown"
    end

    test "tilde keys with modifiers" do
      result = KittyKeyboard.parse("\x1B[3;5:1~")
      assert result.name == "delete"
      assert result.ctrl == true
    end
  end

  describe "edge cases" do
    test "invalid codepoint above U+10FFFF returns safe empty keypress" do
      result = KittyKeyboard.parse("\x1B[1114112u")
      assert result.name == ""
      assert result.is_kitty_protocol == true
    end

    test "surrogate codepoint returns safe empty keypress" do
      result = KittyKeyboard.parse("\x1B[55296u")
      assert result.name == ""
    end

    test "invalid text codepoint replaced with fallback" do
      result = KittyKeyboard.parse("\x1B[97;1:1;1114112u")
      assert result.text == "?"
    end

    test "malformed modifier 0 does not set all flags" do
      result = KittyKeyboard.parse("\x1B[97;0u")
      assert result.ctrl == false
      assert result.shift == false
      assert result.meta == false
      assert result.option == false
    end
  end

  describe "legacy fallback" do
    test "non-kitty sequences fall back to legacy parsing" do
      result = KittyKeyboard.parse("\x1B[A")
      assert result == nil
    end

    test "non-kitty ctrl+c" do
      result = KittyKeyboard.parse("\x03")
      assert result == nil
    end
  end

  describe "isPrintable" do
    test "true for regular characters" do
      result = KittyKeyboard.parse("\x1B[97u")
      assert result.is_printable == true
    end

    test "true for digits" do
      result = KittyKeyboard.parse("\x1B[48u")
      assert result.is_printable == true
      assert result.name == "0"
    end

    test "true for symbols" do
      result = KittyKeyboard.parse("\x1B[33u")
      assert result.is_printable == true
      assert result.name == "!"
    end

    test "true for emoji" do
      result = KittyKeyboard.parse("\x1B[128512u")
      assert result.is_printable == true
    end

    test "false for escape" do
      result = KittyKeyboard.parse("\x1B[27u")
      assert result.is_printable == false
    end

    test "true for return" do
      result = KittyKeyboard.parse("\x1B[13u")
      assert result.is_printable == true
    end

    test "false for tab" do
      result = KittyKeyboard.parse("\x1B[9u")
      assert result.is_printable == false
    end

    test "true for space" do
      result = KittyKeyboard.parse("\x1B[32u")
      assert result.is_printable == true
    end

    test "false for backspace" do
      result = KittyKeyboard.parse("\x1B[8u")
      assert result.is_printable == false
    end

    test "false for ctrl+letter" do
      result = KittyKeyboard.parse("\x1B[1u")
      assert result.is_printable == false
    end

    test "false for special keys (arrows)" do
      result = KittyKeyboard.parse("\x1B[1;1:1A")
      assert result.is_printable == false
    end

    test "capslock (57358) is non-printable" do
      result = KittyKeyboard.parse("\x1B[57358u")
      assert result.name == "capslock"
      assert result.is_printable == false
    end

    test "printscreen (57361) is non-printable" do
      result = KittyKeyboard.parse("\x1B[57361u")
      assert result.name == "printscreen"
      assert result.is_printable == false
    end

    test "f13 (57376) is non-printable" do
      result = KittyKeyboard.parse("\x1B[57376u")
      assert result.name == "f13"
      assert result.is_printable == false
    end

    test "media key (57428 mediaplay) is non-printable" do
      result = KittyKeyboard.parse("\x1B[57428u")
      assert result.name == "mediaplay"
      assert result.is_printable == false
    end

    test "modifier-only key (57441 leftshift) is non-printable" do
      result = KittyKeyboard.parse("\x1B[57441u")
      assert result.name == "leftshift"
      assert result.is_printable == false
    end

    test "modifier-only key (57442 leftcontrol) is non-printable" do
      result = KittyKeyboard.parse("\x1B[57442u")
      assert result.name == "leftcontrol"
      assert result.is_printable == false
    end

    test "kp keys (57399 kp0) are non-printable" do
      result = KittyKeyboard.parse("\x1B[57399u")
      assert result.name == "kp0"
      assert result.is_printable == false
    end

    test "scrolllock (57359) is non-printable" do
      result = KittyKeyboard.parse("\x1B[57359u")
      assert result.name == "scrolllock"
      assert result.is_printable == false
    end

    test "numlock (57360) is non-printable" do
      result = KittyKeyboard.parse("\x1B[57360u")
      assert result.name == "numlock"
      assert result.is_printable == false
    end

    test "pause (57362) is non-printable" do
      result = KittyKeyboard.parse("\x1B[57362u")
      assert result.name == "pause"
      assert result.is_printable == false
    end

    test "volume keys are non-printable" do
      result = KittyKeyboard.parse("\x1B[57438u")
      assert result.name == "lowervolume"
      assert result.is_printable == false

      result = KittyKeyboard.parse("\x1B[57439u")
      assert result.name == "raisevolume"
      assert result.is_printable == false

      result = KittyKeyboard.parse("\x1B[57440u")
      assert result.name == "mutevolume"
      assert result.is_printable == false
    end
  end

  describe "protocol lifecycle" do
    test "enable sequence with default flags" do
      seq = KittyKeyboard.enable_sequence()
      assert seq == "\x1B[>1u"
    end

    test "enable sequence with custom flags" do
      seq = KittyKeyboard.enable_sequence([:disambiguate_escape_codes, :report_event_types])
      assert seq == "\x1B[>3u"
    end

    test "disable sequence" do
      seq = KittyKeyboard.disable_sequence()
      assert seq == "\x1B[>0u"
    end

    test "kitty_sequence? matches kitty protocol sequences" do
      assert KittyKeyboard.kitty_sequence?("\x1B[97u") == true
      assert KittyKeyboard.kitty_sequence?("\x1B[1;1:1A") == true
      assert KittyKeyboard.kitty_sequence?("\x1B[A") == false
      assert KittyKeyboard.kitty_sequence?("hello") == false
    end

    test "resolve_flags with empty list returns 0" do
      assert KittyKeyboard.resolve_flags([]) == 0
    end

    test "resolve_flags with single flag" do
      assert KittyKeyboard.resolve_flags([:disambiguate_escape_codes]) == 1
      assert KittyKeyboard.resolve_flags([:report_event_types]) == 2
    end

    test "resolve_flags with multiple flags" do
      assert KittyKeyboard.resolve_flags([:disambiguate_escape_codes, :report_event_types]) == 3
    end

    test "flags returns correct map" do
      flags = KittyKeyboard.flags()
      assert flags.disambiguate_escape_codes == 1
      assert flags.report_event_types == 2
      assert flags.report_alternate_keys == 4
      assert flags.report_all_keys_as_escape_codes == 8
      assert flags.report_associated_text == 16
    end

    test "modifiers returns correct map" do
      mods = KittyKeyboard.modifiers()
      assert mods.shift == 1
      assert mods.alt == 2
      assert mods.ctrl == 4
      assert mods.super == 8
      assert mods.hyper == 16
      assert mods.meta == 32
      assert mods.caps_lock == 64
      assert mods.num_lock == 128
    end

    test "valid_codepoint? returns true for valid codepoints" do
      assert KittyKeyboard.valid_codepoint?(0) == true
      assert KittyKeyboard.valid_codepoint?(97) == true
      assert KittyKeyboard.valid_codepoint?(0x10FFFF) == true
    end

    test "valid_codepoint? returns false for invalid codepoints" do
      assert KittyKeyboard.valid_codepoint?(0x110000) == false
      assert KittyKeyboard.valid_codepoint?(0xD800) == false
      assert KittyKeyboard.valid_codepoint?(0xDFFF) == false
    end
  end
end
