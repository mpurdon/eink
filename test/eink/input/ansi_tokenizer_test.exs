defmodule Eink.Input.AnsiTokenizerTest do
  use ExUnit.Case, async: true

  alias Eink.Input.AnsiTokenizer

  describe "has_ansi_control_characters?/1" do
    test "returns false for plain text" do
      refute AnsiTokenizer.has_ansi_control_characters?("hello")
    end

    test "returns true for text with ESC character" do
      assert AnsiTokenizer.has_ansi_control_characters?("\e[31mhello")
    end

    test "returns true for text with C1 control characters" do
      assert AnsiTokenizer.has_ansi_control_characters?("hello\x9B")
    end
  end

  describe "tokenize_ansi/1 - plain text" do
    test "tokenizes plain text" do
      assert AnsiTokenizer.tokenize_ansi("hello") == [%{type: :text, value: "hello"}]
    end
  end

  describe "tokenize_ansi/1 - ESC CSI sequences" do
    test "tokenizes ESC CSI SGR sequence" do
      tokens = AnsiTokenizer.tokenize_ansi("A\e[31mB")

      assert Enum.map(tokens, & &1.type) == [:text, :csi, :text]
      assert Enum.at(tokens, 0) == %{type: :text, value: "A"}
      assert Enum.at(tokens, 2) == %{type: :text, value: "B"}

      csi_token = Enum.at(tokens, 1)
      assert csi_token.type == :csi
      assert csi_token.value == "\e[31m"
      assert csi_token.parameter_string == "31"
      assert csi_token.intermediate_string == ""
      assert csi_token.final_character == "m"
    end

    test "tokenizes CSI sequence with intermediates" do
      tokens = AnsiTokenizer.tokenize_ansi("A\e[2 qB")

      assert Enum.map(tokens, & &1.type) == [:text, :csi, :text]

      csi_token = Enum.at(tokens, 1)
      assert csi_token.type == :csi
      assert csi_token.value == "\e[2 q"
      assert csi_token.parameter_string == "2"
      assert csi_token.intermediate_string == " "
      assert csi_token.final_character == "q"
    end
  end

  describe "tokenize_ansi/1 - C1 CSI sequences" do
    test "tokenizes C1 CSI sequence" do
      tokens = AnsiTokenizer.tokenize_ansi("A\x9B2 qB")

      assert Enum.map(tokens, & &1.type) == [:text, :csi, :text]

      csi_token = Enum.at(tokens, 1)
      assert csi_token.type == :csi
      assert csi_token.value == "\x9B2 q"
      assert csi_token.parameter_string == "2"
      assert csi_token.intermediate_string == " "
      assert csi_token.final_character == "q"
    end

    test "tokenizes C1 SGR CSI sequence" do
      tokens = AnsiTokenizer.tokenize_ansi("A\x9B31mB")

      assert Enum.map(tokens, & &1.type) == [:text, :csi, :text]

      csi_token = Enum.at(tokens, 1)
      assert csi_token.type == :csi
      assert csi_token.value == "\x9B31m"
      assert csi_token.parameter_string == "31"
      assert csi_token.intermediate_string == ""
      assert csi_token.final_character == "m"
    end
  end

  describe "tokenize_ansi/1 - OSC control strings" do
    test "tokenizes OSC control string with ST terminator" do
      tokens = AnsiTokenizer.tokenize_ansi("A\e]8;;https://example.com\e\\B")

      assert Enum.map(tokens, & &1.type) == [:text, :osc, :text]

      osc_token = Enum.at(tokens, 1)
      assert osc_token.type == :osc
      assert osc_token.value == "\e]8;;https://example.com\e\\"
    end

    test "tokenizes C1 OSC with C1 ST terminator" do
      tokens = AnsiTokenizer.tokenize_ansi("A\x9D8;;https://example.com\x9CB")

      assert Enum.map(tokens, & &1.type) == [:text, :osc, :text]

      osc_token = Enum.at(tokens, 1)
      assert osc_token.type == :osc
      assert osc_token.value == "\x9D8;;https://example.com\x9C"
    end

    test "tokenizes C1 OSC with ESC ST terminator" do
      tokens = AnsiTokenizer.tokenize_ansi("A\x9D8;;https://example.com\e\\B")

      assert Enum.map(tokens, & &1.type) == [:text, :osc, :text]

      osc_token = Enum.at(tokens, 1)
      assert osc_token.type == :osc
      assert osc_token.value == "\x9D8;;https://example.com\e\\"
    end

    test "tokenizes C1 OSC control string with BEL terminator" do
      tokens = AnsiTokenizer.tokenize_ansi("A\x9D8;;https://example.com\x07B")

      assert Enum.map(tokens, & &1.type) == [:text, :osc, :text]

      osc_token = Enum.at(tokens, 1)
      assert osc_token.type == :osc
      assert osc_token.value == "\x9D8;;https://example.com\x07"
    end
  end

  describe "tokenize_ansi/1 - DCS control strings" do
    test "tokenizes tmux DCS passthrough as one control string token" do
      tokens = AnsiTokenizer.tokenize_ansi("A\ePtmux;\e\e]8;;https://example.com\e\e\\\e\\B")

      assert Enum.map(tokens, & &1.type) == [:text, :dcs, :text]

      dcs_token = Enum.at(tokens, 1)
      assert dcs_token.type == :dcs
      assert String.starts_with?(dcs_token.value, "\ePtmux;")
      assert String.ends_with?(dcs_token.value, "\e\\")
    end

    test "tokenizes DCS with BEL in payload until ST terminator" do
      tokens = AnsiTokenizer.tokenize_ansi("A\ePpayload\x07still-payload\e\\B")

      assert Enum.map(tokens, & &1.type) == [:text, :dcs, :text]

      dcs_token = Enum.at(tokens, 1)
      assert dcs_token.type == :dcs
      assert String.contains?(dcs_token.value, "\x07")
      assert String.ends_with?(dcs_token.value, "\e\\")
    end
  end

  describe "tokenize_ansi/1 - SOS control strings" do
    test "tokenizes ESC SOS control string with ST terminator" do
      tokens = AnsiTokenizer.tokenize_ansi("A\eXpayload\e\\B")

      assert Enum.map(tokens, & &1.type) == [:text, :sos, :text]

      sos_token = Enum.at(tokens, 1)
      assert sos_token.type == :sos
      assert sos_token.value == "\eXpayload\e\\"
    end

    test "tokenizes ESC SOS control string with C1 ST terminator" do
      tokens = AnsiTokenizer.tokenize_ansi("A\eXpayload\x9CB")

      assert Enum.map(tokens, & &1.type) == [:text, :sos, :text]

      sos_token = Enum.at(tokens, 1)
      assert sos_token.type == :sos
      assert sos_token.value == "\eXpayload\x9C"
    end

    test "tokenizes C1 SOS control string with C1 ST terminator" do
      tokens = AnsiTokenizer.tokenize_ansi("A\x98payload\x9CB")

      assert Enum.map(tokens, & &1.type) == [:text, :sos, :text]

      sos_token = Enum.at(tokens, 1)
      assert sos_token.type == :sos
      assert sos_token.value == "\x98payload\x9C"
    end

    test "tokenizes C1 SOS control string with ESC ST terminator" do
      tokens = AnsiTokenizer.tokenize_ansi("A\x98payload\e\\B")

      assert Enum.map(tokens, & &1.type) == [:text, :sos, :text]

      sos_token = Enum.at(tokens, 1)
      assert sos_token.type == :sos
      assert sos_token.value == "\x98payload\e\\"
    end

    test "tokenizes SOS with escaped ESC in payload until final ST terminator" do
      tokens = AnsiTokenizer.tokenize_ansi("A\eXfoo\e\e\\bar\e\\B")

      assert Enum.map(tokens, & &1.type) == [:text, :sos, :text]

      sos_token = Enum.at(tokens, 1)
      assert sos_token.type == :sos
      assert String.contains?(sos_token.value, "\e\e\\")
      assert String.ends_with?(sos_token.value, "\e\\")
    end
  end

  describe "tokenize_ansi/1 - ESC sequences" do
    test "tokenizes ESC ST sequence as ESC token" do
      tokens = AnsiTokenizer.tokenize_ansi("A\e\\B")

      assert Enum.map(tokens, & &1.type) == [:text, :esc, :text]

      esc_token = Enum.at(tokens, 1)
      assert esc_token.type == :esc
      assert esc_token.value == "\e\\"
      assert esc_token.intermediate_string == ""
      assert esc_token.final_character == "\\"
    end
  end

  describe "tokenize_ansi/1 - C1 controls" do
    test "tokenizes standalone C1 controls as c1 tokens" do
      tokens = AnsiTokenizer.tokenize_ansi("A\x85B\x8EC")

      assert Enum.map(tokens, & &1.type) == [:text, :c1, :text, :c1, :text]

      c1_token1 = Enum.at(tokens, 1)
      c1_token2 = Enum.at(tokens, 3)

      assert c1_token1.type == :c1
      assert c1_token1.value == "\x85"

      assert c1_token2.type == :c1
      assert c1_token2.value == "\x8E"
    end
  end

  describe "tokenize_ansi/1 - invalid sequences" do
    test "tokenizes incomplete CSI as invalid and stops" do
      tokens = AnsiTokenizer.tokenize_ansi("A\e[")

      assert tokens == [
               %{type: :text, value: "A"},
               %{type: :invalid, value: "\e["}
             ]
    end

    test "tokenizes incomplete ESC intermediate sequence as invalid and stops" do
      tokens = AnsiTokenizer.tokenize_ansi("A\e#")

      assert tokens == [
               %{type: :text, value: "A"},
               %{type: :invalid, value: "\e#"}
             ]
    end

    test "ignores lone ESC before non-final byte" do
      tokens = AnsiTokenizer.tokenize_ansi("A\e\x07B")

      assert tokens == [
               %{type: :text, value: "A"},
               %{type: :text, value: "\x07B"}
             ]
    end

    test "tokenizes incomplete C1 CSI as invalid and stops" do
      tokens = AnsiTokenizer.tokenize_ansi("A\x9B31")

      assert tokens == [
               %{type: :text, value: "A"},
               %{type: :invalid, value: "\x9B31"}
             ]
    end

    test "tokenizes incomplete C1 OSC as invalid and stops" do
      tokens = AnsiTokenizer.tokenize_ansi("A\x9D8;;https://example.com")

      assert tokens == [
               %{type: :text, value: "A"},
               %{type: :invalid, value: "\x9D8;;https://example.com"}
             ]
    end

    test "tokenizes ESC SOS with BEL terminator as invalid and stops" do
      tokens = AnsiTokenizer.tokenize_ansi("A\eXpayload\x07B")

      assert tokens == [
               %{type: :text, value: "A"},
               %{type: :invalid, value: "\eXpayload\x07B"}
             ]
    end

    test "tokenizes C1 SOS with BEL terminator as invalid and stops" do
      tokens = AnsiTokenizer.tokenize_ansi("A\x98payload\x07B")

      assert tokens == [
               %{type: :text, value: "A"},
               %{type: :invalid, value: "\x98payload\x07B"}
             ]
    end

    test "tokenizes incomplete C1 SOS as invalid and stops" do
      tokens = AnsiTokenizer.tokenize_ansi("A\x98payload")

      assert tokens == [
               %{type: :text, value: "A"},
               %{type: :invalid, value: "\x98payload"}
             ]
    end

    test "tokenizes incomplete ESC SOS as invalid and stops" do
      tokens = AnsiTokenizer.tokenize_ansi("A\eXpayload")

      assert tokens == [
               %{type: :text, value: "A"},
               %{type: :invalid, value: "\eXpayload"}
             ]
    end
  end
end
