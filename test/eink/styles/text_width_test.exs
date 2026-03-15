defmodule Eink.Styles.TextWidthTest do
  use ExUnit.Case, async: true

  alias Eink.Output.MeasureText
  alias Eink.Styles

  describe "wide character handling" do
    test "CJK characters occupy correct width" do
      assert MeasureText.string_width("\u{4F60}\u{597D}") == 4
      assert MeasureText.string_width("\u{3053}\u{3093}\u{306B}\u{3061}\u{306F}") == 10
    end

    test "emoji occupies correct width" do
      assert MeasureText.string_width("\u{1F389}") == 2
      assert MeasureText.string_width("\u{1F354}") == 2
      assert MeasureText.string_width("\u{23F3}") == 2
    end

    test "variation selector emoji has correct width" do
      assert MeasureText.string_width("\u{1F321}\u{FE0F}") == 2
      assert MeasureText.string_width("\u{26A0}\u{FE0F}") == 2
      assert MeasureText.string_width("\u{2705}") == 2
    end

    test "mixed ASCII and wide characters align correctly" do
      emoji = "\u{1F354}"
      assert MeasureText.string_width("ab" <> emoji <> "cd") == 6
      assert MeasureText.string_width("ab\u{4F60}\u{597D}cd") == 8
    end
  end

  describe "ANSI handling" do
    test "ANSI styled text does not affect layout width" do
      assert MeasureText.measure_width("\e[31mhello\e[0m") == 5
      assert MeasureText.measure_width("\e[1m\e[31mhello\e[0m\e[22m") == 5
    end

    test "256-color ANSI codes are stripped" do
      assert MeasureText.measure_width("\e[38;5;196mred\e[0m") == 3
    end

    test "RGB ANSI codes are stripped" do
      assert MeasureText.measure_width("\e[38;2;255;0;0mred\e[0m") == 3
    end

    test "complex ANSI sequences are stripped" do
      assert MeasureText.measure_width("\e[1;31;42mcolored\e[0m") == 7
    end
  end

  describe "measure/1" do
    test "empty text has zero dimensions" do
      assert MeasureText.measure("") == %{width: 0, height: 0}
    end

    test "single line has height 1" do
      result = MeasureText.measure("hello")
      assert result.height == 1
    end

    test "multiline has correct height" do
      result = MeasureText.measure("hello\nworld\nfoo")
      assert result.height == 3
    end

    test "widest line determines width" do
      result = MeasureText.measure("a\nfoo\nhi")
      assert result.width == 3
    end

    test "wide characters in multiline" do
      result = MeasureText.measure("\u{1F354}\u{1F35F}\nabc")
      assert result.width == 4
      assert result.height == 2
    end
  end

  describe "widest_line/1" do
    test "single line returns its width" do
      assert MeasureText.widest_line("hello") == 5
    end

    test "multiline returns max width" do
      assert MeasureText.widest_line("hi\nhello\nhey") == 5
    end

    test "empty string returns 0" do
      assert MeasureText.widest_line("") == 0
    end

    test "handles wide characters" do
      assert MeasureText.widest_line("\u{4F60}\u{597D}\nhello") == 5
    end
  end

  describe "strip_ansi/1" do
    test "removes simple ANSI codes" do
      assert MeasureText.strip_ansi("\e[31mhello\e[0m") == "hello"
    end

    test "removes multiple ANSI codes" do
      assert MeasureText.strip_ansi("\e[1m\e[31mhello\e[0m\e[22m") == "hello"
    end

    test "handles text without ANSI codes" do
      assert MeasureText.strip_ansi("hello") == "hello"
    end

    test "handles empty string" do
      assert MeasureText.strip_ansi("") == ""
    end
  end

  describe "cache" do
    test "caches measurement results" do
      Eink.Output.MeasureText.ensure_started()
      MeasureText.clear_cache()

      result1 = MeasureText.measure("test-cache-string")
      result2 = MeasureText.measure("test-cache-string")

      assert result1 == result2
      assert MeasureText.cache_size() >= 1
    end
  end

  describe "Styles integration" do
    test "padding affects total dimensions" do
      styles = Styles.new(padding: 2)
      h_padding = Styles.total_horizontal_padding(styles)
      v_padding = Styles.total_vertical_padding(styles)

      assert h_padding == 4
      assert v_padding == 4
    end

    test "margin affects total dimensions" do
      styles = Styles.new(margin: 1)
      h_margin = Styles.total_horizontal_margin(styles)
      v_margin = Styles.total_vertical_margin(styles)

      assert h_margin == 2
      assert v_margin == 2
    end

    test "border affects total dimensions" do
      styles = Styles.new(borderStyle: :single)
      widths = Styles.get_border_widths(styles)

      assert widths.top == 1
      assert widths.bottom == 1
      assert widths.left == 1
      assert widths.right == 1
    end
  end

  describe "empty text handling" do
    test "empty Text does not affect sibling layout" do
      empty_width = MeasureText.measure_width("")
      assert empty_width == 0
    end

    test "only newlines have zero width" do
      result = MeasureText.measure("\n\n")
      assert result.width == 0
      assert result.height == 3
    end
  end
end
