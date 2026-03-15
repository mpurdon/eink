defmodule Eink.Output.MeasureTextTest do
  use ExUnit.Case, async: true

  alias Eink.Output.MeasureText

  describe "measure/1" do
    test "measures single word" do
      assert MeasureText.measure("constructor") == %{width: 11, height: 1}
    end

    test "measures empty string" do
      assert MeasureText.measure("") == %{width: 0, height: 0}
    end

    test "measures multiline text" do
      result = MeasureText.measure("hello\nworld")
      assert result.width == 5
      assert result.height == 2
    end

    test "measures multiline text with varying line lengths" do
      result = MeasureText.measure("a\nfoo\nhi")
      assert result.width == 3
      assert result.height == 3
    end

    test "measures text with trailing newline" do
      result = MeasureText.measure("hello\n")
      assert result.width == 5
      assert result.height == 2
    end

    test "measures text with only newlines" do
      result = MeasureText.measure("\n\n")
      assert result.width == 0
      assert result.height == 3
    end

    test "returns cached result on repeated calls" do
      first = MeasureText.measure("cached-test")
      assert first.width == 11
      assert first.height == 1

      second = MeasureText.measure("cached-test")
      assert first == second
    end

    test "measures text with ANSI escape sequences" do
      result = MeasureText.measure("\e[31mred\e[0m")
      assert result.width == 3
      assert result.height == 1
    end

    test "measures text with 256-color ANSI" do
      result = MeasureText.measure("\e[38;5;196mred\e[0m")
      assert result.width == 3
      assert result.height == 1
    end

    test "measures text with wide characters" do
      result = MeasureText.measure("\u{4F60}\u{597D}")
      assert result.width == 4
      assert result.height == 1
    end

    test "measures multiline with wide characters" do
      result = MeasureText.measure("\u{1F354}\u{1F35F}\nabc")
      assert result.width == 4
      assert result.height == 2
    end
  end

  describe "measure_width/1" do
    test "measures width of ascii text" do
      assert MeasureText.measure_width("hello") == 5
    end

    test "ignores ANSI codes" do
      assert MeasureText.measure_width("\e[31mhello\e[0m") == 5
    end
  end

  describe "string_width/1" do
    test "counts regular characters as width 1" do
      assert MeasureText.string_width("hello") == 5
    end

    test "counts CJK characters as width 2" do
      assert MeasureText.string_width("\u{4F60}\u{597D}") == 4
    end

    test "counts emoji as width 2" do
      assert MeasureText.string_width("\u{1F389}") == 2
    end

    test "variation selector emoji has width 2" do
      assert MeasureText.string_width("\u{1F321}\u{FE0F}") == 2
    end
  end

  describe "strip_ansi/1" do
    test "removes simple ANSI codes" do
      assert MeasureText.strip_ansi("\e[31mhello\e[0m") == "hello"
    end

    test "removes 256-color ANSI codes" do
      assert MeasureText.strip_ansi("\e[38;5;196mred\e[0m") == "red"
    end

    test "removes RGB ANSI codes" do
      assert MeasureText.strip_ansi("\e[38;2;255;0;0mred\e[0m") == "red"
    end
  end
end
