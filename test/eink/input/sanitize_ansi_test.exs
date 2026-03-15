defmodule Eink.Input.SanitizeAnsiTest do
  use ExUnit.Case, async: true

  alias Eink.Input.SanitizeAnsi

  # Simple ANSI stripper for testing
  defp strip_ansi(string) do
    string
    |> String.replace(~r/\e\[[0-9;:]*[a-zA-Z]/, "")
    |> String.replace(~r/\e\].*?(\e\\|\x07|\x9C)/, "")
    |> String.replace(~r/\x9B[0-9;:]*[a-zA-Z]/, "")
    |> String.replace(~r/[\x80-\x9F]/, "")
  end

  test "preserves plain text" do
    assert SanitizeAnsi.sanitize_ansi("hello") == "hello"
  end

  test "preserves SGR sequences" do
    output = SanitizeAnsi.sanitize_ansi("A\e[38:2::255:100:0mcolor\e[0mB")

    assert String.contains?(output, "\e[38:2::255:100:0m")
    assert String.contains?(output, "\e[0m")
    assert strip_ansi(output) == "AcolorB"
  end

  test "preserves OSC hyperlinks" do
    output = SanitizeAnsi.sanitize_ansi("\e]8;;https://example.com\e\\link\e]8;;\e\\")

    assert String.contains?(output, "\e]8;;https://example.com")
    assert strip_ansi(output) == "link"
  end

  test "preserves OSC hyperlinks terminated by C1 ST" do
    output = SanitizeAnsi.sanitize_ansi("\e]8;;https://example.com\x9Clink\e]8;;\e\\")

    assert String.contains?(output, "\e]8;;https://example.com\x9C")
    assert strip_ansi(output) == "link"
  end

  test "preserves C1 OSC hyperlinks terminated by C1 ST" do
    input = "\x9D8;;https://example.com\x9Clink\x9D8;;\x9C"
    output = SanitizeAnsi.sanitize_ansi(input)

    assert String.contains?(output, "\x9D8;;https://example.com\x9C")
    assert output == input
  end

  test "preserves C1 OSC hyperlinks terminated by ESC ST" do
    input = "\x9D8;;https://example.com\e\\link\x9D8;;\e\\"
    output = SanitizeAnsi.sanitize_ansi(input)

    assert String.contains?(output, "\x9D8;;https://example.com\e\\")
    assert output == input
  end

  test "preserves C1 OSC hyperlinks terminated by BEL" do
    input = "\x9D8;;https://example.com\x07link\x9D8;;\x07"
    output = SanitizeAnsi.sanitize_ansi(input)

    assert String.contains?(output, "\x9D8;;https://example.com\x07")
    assert output == input
  end

  test "strips non-SGR CSI sequences as complete units" do
    output = SanitizeAnsi.sanitize_ansi("A\e[>4;2mB\e[2 qC")

    refute String.contains?(output, "4;2m")
    refute String.contains?(output, " q")
    assert strip_ansi(output) == "ABC"
  end

  test "strips C1 non-SGR CSI sequences as complete units" do
    output = SanitizeAnsi.sanitize_ansi("A\x9B>4;2mB\x9B2 qC")

    refute String.contains?(output, "4;2m")
    refute String.contains?(output, " q")
    assert strip_ansi(output) == "ABC"
  end

  test "preserves C1 SGR CSI sequences" do
    output = SanitizeAnsi.sanitize_ansi("A\x9B31mgreen\x9B0mB")

    assert String.contains?(output, "\x9B31m")
    assert String.contains?(output, "\x9B0m")
    assert strip_ansi(output) == "AgreenB"
  end

  test "strips private-parameter m-sequences that are not SGR" do
    output = SanitizeAnsi.sanitize_ansi("A\e[>4;2mB")

    refute String.contains?(output, "\e[>4;2m")
    assert strip_ansi(output) == "AB"
  end

  test "strips tmux DCS passthrough wrappers with escaped ST payload terminators" do
    wrapped_hyperlink_start = "\ePtmux;\e\e]8;;https://example.com\e\e\\\e\\"
    wrapped_hyperlink_end = "\ePtmux;\e\e]8;;\e\e\\\e\\"
    output = SanitizeAnsi.sanitize_ansi("#{wrapped_hyperlink_start}link#{wrapped_hyperlink_end}")

    refute String.contains?(output, "tmux;")
    refute String.contains?(output, "\eP")
    assert strip_ansi(output) == "link"
  end

  test "strips incomplete DCS passthrough to avoid payload leaks" do
    output = SanitizeAnsi.sanitize_ansi("A\ePtmux;\e" <> "link")

    refute String.contains?(output, "tmux;")
    assert strip_ansi(output) == "A"
  end

  test "strips DCS control strings with BEL in payload until ST terminator" do
    output = SanitizeAnsi.sanitize_ansi("A\ePpayload\x07still-payload\e\\B")

    refute String.contains?(output, "payload")
    refute String.contains?(output, "still-payload")
    assert strip_ansi(output) == "AB"
  end

  test "strips ESC SOS control strings as complete units" do
    output = SanitizeAnsi.sanitize_ansi("A\eXpayload\e\\B")

    refute String.contains?(output, "payload")
    assert strip_ansi(output) == "AB"
  end

  test "strips ESC SOS with C1 ST terminator" do
    output = SanitizeAnsi.sanitize_ansi("A\eXpayload\x9CB")

    refute String.contains?(output, "payload")
    assert strip_ansi(output) == "AB"
  end

  test "strips C1 SOS with C1 ST terminator" do
    output = SanitizeAnsi.sanitize_ansi("A\x98payload\x9CB")

    refute String.contains?(output, "payload")
    assert strip_ansi(output) == "AB"
  end

  test "strips C1 SOS with ESC ST terminator" do
    output = SanitizeAnsi.sanitize_ansi("A\x98payload\e\\B")

    refute String.contains?(output, "payload")
    assert strip_ansi(output) == "AB"
  end

  test "strips ESC SOS with BEL terminator as malformed" do
    output = SanitizeAnsi.sanitize_ansi("A\eXpayload\x07B")

    refute String.contains?(output, "payload")
    assert strip_ansi(output) == "A"
  end

  test "strips C1 SOS with BEL terminator as malformed" do
    output = SanitizeAnsi.sanitize_ansi("A\x98payload\x07B")

    refute String.contains?(output, "payload")
    assert strip_ansi(output) == "A"
  end

  test "strips incomplete ESC SOS to avoid payload leaks" do
    output = SanitizeAnsi.sanitize_ansi("A\eXpayload")

    refute String.contains?(output, "payload")
    assert strip_ansi(output) == "A"
  end

  test "strips incomplete C1 SOS to avoid payload leaks" do
    output = SanitizeAnsi.sanitize_ansi("A\x98payload")

    refute String.contains?(output, "payload")
    assert strip_ansi(output) == "A"
  end

  test "strips SOS with escaped ESC in payload until final ST terminator" do
    output = SanitizeAnsi.sanitize_ansi("A\eXfoo\e\e\\bar\e\\B")

    refute String.contains?(output, "foo")
    refute String.contains?(output, "bar")
    assert strip_ansi(output) == "AB"
  end

  test "preserves SGR around stripped SOS control strings" do
    output = SanitizeAnsi.sanitize_ansi("A\e[31mR\e[0m\eXpayload\e\\B")

    assert String.contains?(output, "\e[31m")
    assert String.contains?(output, "\e[0m")
    refute String.contains?(output, "payload")
    assert strip_ansi(output) == "ARB"
  end

  test "strips ESC ST sequences" do
    output = SanitizeAnsi.sanitize_ansi("A\e\\B")

    refute String.contains?(output, "\e\\")
    assert strip_ansi(output) == "AB"
  end

  test "strips malformed ESC with intermediates and non-final bytes" do
    output = SanitizeAnsi.sanitize_ansi("A\e#\x07payload")

    refute String.contains?(output, "payload")
    assert strip_ansi(output) == "A"
  end

  test "strips incomplete CSI after preserving prior SGR content" do
    output = SanitizeAnsi.sanitize_ansi("A\e[31mB\e[")

    assert String.contains?(output, "\e[31m")
    assert strip_ansi(output) == "AB"
  end

  test "strips standalone ST bytes" do
    output = SanitizeAnsi.sanitize_ansi("A\x9CB")

    refute String.contains?(output, "\x9C")
    assert strip_ansi(output) == "AB"
  end

  test "strips standalone C1 control characters" do
    output = SanitizeAnsi.sanitize_ansi("A\x85B\x8EC")

    refute String.contains?(output, "\x85")
    refute String.contains?(output, "\x8E")
    assert strip_ansi(output) == "ABC"
  end
end
