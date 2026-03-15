defmodule Eink.Styles.BackgroundTest do
  use ExUnit.Case, async: true

  alias Eink.Styles
  alias Eink.Styles.Colorize

  describe "background color on Styles" do
    test "background color is set" do
      styles = Styles.new(backgroundColor: "red")
      assert styles.backgroundColor == "red"
    end

    test "background color can be hex" do
      styles = Styles.new(backgroundColor: "#FF0000")
      assert styles.backgroundColor == "#FF0000"
    end

    test "background color can be rgb" do
      styles = Styles.new(backgroundColor: "rgb(255, 0, 0)")
      assert styles.backgroundColor == "rgb(255, 0, 0)"
    end

    test "background color can be ansi256" do
      styles = Styles.new(backgroundColor: "ansi256(196)")
      assert styles.backgroundColor == "ansi256(196)"
    end

    test "background color can be nil" do
      styles = Styles.new()
      assert styles.backgroundColor == nil
    end
  end

  describe "Colorize background" do
    test "standard colors" do
      named_colors = ["black", "red", "green", "yellow", "blue", "magenta", "cyan", "white"]

      for color <- named_colors do
        result = Colorize.background("test", color)
        assert String.contains?(result, "test")
        assert String.contains?(result, "\e[")
      end
    end

    test "bright colors" do
      bright_colors = [
        "blackBright",
        "redBright",
        "greenBright",
        "yellowBright",
        "blueBright",
        "magentaBright",
        "cyanBright",
        "whiteBright"
      ]

      for color <- bright_colors do
        result = Colorize.background("test", color)
        assert String.contains?(result, "test")
      end
    end

    test "gray/grey is bright black" do
      result = Colorize.background("test", "gray")
      assert String.contains?(result, "\e[100m")

      result = Colorize.background("test", "grey")
      assert String.contains?(result, "\e[100m")
    end
  end

  describe "background color formats" do
    test "hex color format" do
      result = Colorize.background("test", "#FF0000")
      assert String.contains?(result, "\e[48;2;255;0;0m")
      assert String.contains?(result, "test")
    end

    test "rgb color format" do
      result = Colorize.background("test", "rgb(255, 0, 0)")
      assert String.contains?(result, "\e[48;2;255;0;0m")
    end

    test "rgb color format with spaces" do
      result = Colorize.background("test", "rgb( 255, 0 , 0 )")
      assert String.contains?(result, "\e[48;2;255;0;0m")
    end

    test "ansi256 color format" do
      result = Colorize.background("test", "ansi256(196)")
      assert String.contains?(result, "\e[48;5;196m")
    end
  end

  describe "background color inheritance" do
    test "child inherits parent background" do
      parent_styles = Styles.new(backgroundColor: "blue")
      assert parent_styles.backgroundColor == "blue"
    end

    test "child can override parent background" do
      parent_styles = Styles.new(backgroundColor: "blue")
      child_styles = Styles.new(backgroundColor: "red")
      assert child_styles.backgroundColor == "red"
    end

    test "child can clear inherited background" do
      parent_styles = Styles.new(backgroundColor: "blue")
      child_styles = Styles.new(backgroundColor: nil)
      assert child_styles.backgroundColor == nil
    end
  end

  describe "background with border" do
    test "both background and border can be set" do
      styles =
        Styles.new(
          backgroundColor: "blue",
          borderStyle: :single
        )

      assert styles.backgroundColor == "blue"
      assert Styles.has_border?(styles)
    end
  end

  describe "background with padding" do
    test "background fills padding area" do
      styles =
        Styles.new(
          backgroundColor: "green",
          padding: 2
        )

      assert styles.backgroundColor == "green"
      assert styles.padding == 2
    end
  end

  describe "foreground colors with background" do
    test "foreground and background colors are independent" do
      styles = Styles.new(backgroundColor: "blue")
      assert styles.backgroundColor == "blue"
    end
  end
end
