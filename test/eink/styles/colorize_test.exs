defmodule Eink.Styles.ColorizeTest do
  use ExUnit.Case, async: true

  alias Eink.Styles.Colorize

  describe "foreground/2" do
    test "applies named foreground color" do
      result = Colorize.foreground("hello", "red")
      assert String.contains?(result, "\e[31m")
      assert String.contains?(result, "hello")
      assert String.contains?(result, "\e[39m")
    end

    test "applies blue foreground color" do
      result = Colorize.foreground("hello", "blue")
      assert String.contains?(result, "\e[34m")
    end

    test "applies green foreground color" do
      result = Colorize.foreground("hello", "green")
      assert String.contains?(result, "\e[32m")
    end

    test "returns unchanged string for nil color" do
      assert Colorize.foreground("hello", nil) == "hello"
    end

    test "applies hex foreground color" do
      result = Colorize.foreground("hello", "#FF0000")
      assert String.contains?(result, "\e[38;2;255;0;0m")
      assert String.contains?(result, "hello")
    end

    test "applies rgb foreground color" do
      result = Colorize.foreground("hello", "rgb(255, 0, 0)")
      assert String.contains?(result, "\e[38;2;255;0;0m")
    end

    test "applies ansi256 foreground color" do
      result = Colorize.foreground("hello", "ansi256(196)")
      assert String.contains?(result, "\e[38;5;196m")
    end
  end

  describe "background/2" do
    test "applies named background color" do
      result = Colorize.background("hello", "red")
      assert String.contains?(result, "\e[41m")
      assert String.contains?(result, "hello")
      assert String.contains?(result, "\e[49m")
    end

    test "applies blue background color" do
      result = Colorize.background("hello", "blue")
      assert String.contains?(result, "\e[44m")
    end

    test "applies green background color" do
      result = Colorize.background("hello", "green")
      assert String.contains?(result, "\e[42m")
    end

    test "returns unchanged string for nil color" do
      assert Colorize.background("hello", nil) == "hello"
    end

    test "applies hex background color" do
      result = Colorize.background("hello", "#FF0000")
      assert String.contains?(result, "\e[48;2;255;0;0m")
    end

    test "applies rgb background color" do
      result = Colorize.background("hello", "rgb(255, 0, 0)")
      assert String.contains?(result, "\e[48;2;255;0;0m")
    end

    test "applies ansi256 background color" do
      result = Colorize.background("hello", "ansi256(196)")
      assert String.contains?(result, "\e[48;5;196m")
    end
  end

  describe "dim/1" do
    test "applies dim style" do
      result = Colorize.dim("hello")
      assert result == "\e[2mhello\e[22m"
    end
  end

  describe "bold/1" do
    test "applies bold style" do
      result = Colorize.bold("hello")
      assert result == "\e[1mhello\e[22m"
    end
  end

  describe "italic/1" do
    test "applies italic style" do
      result = Colorize.italic("hello")
      assert result == "\e[3mhello\e[23m"
    end
  end

  describe "underline/1" do
    test "applies underline style" do
      result = Colorize.underline("hello")
      assert result == "\e[4mhello\e[24m"
    end
  end

  describe "strikethrough/1" do
    test "applies strikethrough style" do
      result = Colorize.strikethrough("hello")
      assert result == "\e[9mhello\e[29m"
    end
  end

  describe "inverse/1" do
    test "applies inverse style" do
      result = Colorize.inverse("hello")
      assert result == "\e[7mhello\e[27m"
    end
  end

  describe "named_color?/1" do
    test "returns true for valid named colors" do
      assert Colorize.named_color?("red")
      assert Colorize.named_color?("blue")
      assert Colorize.named_color?("green")
      assert Colorize.named_color?("cyan")
      assert Colorize.named_color?("magenta")
      assert Colorize.named_color?("yellow")
      assert Colorize.named_color?("white")
      assert Colorize.named_color?("black")
    end

    test "returns false for invalid named colors" do
      refute Colorize.named_color?("notacolor")
      refute Colorize.named_color?("#FF0000")
      refute Colorize.named_color?("rgb(255,0,0)")
    end
  end

  describe "named_colors/0" do
    test "returns list of available colors" do
      colors = Colorize.named_colors()
      assert is_list(colors)
      assert "red" in colors
      assert "blue" in colors
      assert "green" in colors
    end
  end

  describe "bright colors" do
    test "applies bright red foreground" do
      result = Colorize.foreground("hello", "redBright")
      assert String.contains?(result, "\e[91m")
    end

    test "applies bright blue background" do
      result = Colorize.background("hello", "blueBright")
      assert String.contains?(result, "\e[104m")
    end

    test "applies gray/grey foreground" do
      result = Colorize.foreground("hello", "gray")
      assert String.contains?(result, "\e[90m")

      result2 = Colorize.foreground("hello", "grey")
      assert String.contains?(result2, "\e[90m")
    end
  end

  describe "colorize/3" do
    test "foreground type applies foreground color" do
      result = Colorize.colorize("hello", "red", :foreground)
      assert String.contains?(result, "\e[31m")
    end

    test "background type applies background color" do
      result = Colorize.colorize("hello", "red", :background)
      assert String.contains?(result, "\e[41m")
    end

    test "returns unchanged for nil color" do
      assert Colorize.colorize("hello", nil, :foreground) == "hello"
      assert Colorize.colorize("hello", nil, :background) == "hello"
    end

    test "returns unchanged for unknown color" do
      assert Colorize.colorize("hello", "unknowncolor", :foreground) == "hello"
    end
  end
end
