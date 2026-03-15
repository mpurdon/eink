defmodule Eink.Styles.BordersTest do
  use ExUnit.Case, async: true

  alias Eink.Styles

  describe "border styles" do
    test "has border returns true for single style" do
      styles = Styles.new(borderStyle: :single)
      assert Styles.has_border?(styles)
    end

    test "has border returns true for round style" do
      styles = Styles.new(borderStyle: :round)
      assert Styles.has_border?(styles)
    end

    test "has border returns true for double style" do
      styles = Styles.new(borderStyle: :double)
      assert Styles.has_border?(styles)
    end

    test "has border returns true for bold style" do
      styles = Styles.new(borderStyle: :bold)
      assert Styles.has_border?(styles)
    end

    test "has border returns false for none style" do
      styles = Styles.new(borderStyle: :none)
      refute Styles.has_border?(styles)
    end

    test "has border returns false for nil" do
      styles = Styles.new()
      refute Styles.has_border?(styles)
    end
  end

  describe "border widths" do
    test "full border has all widths of 1" do
      styles = Styles.new(borderStyle: :single)
      widths = Styles.get_border_widths(styles)
      assert widths == %{top: 1, right: 1, bottom: 1, left: 1}
    end

    test "hide top border" do
      styles = Styles.new(borderStyle: :single, borderTop: false)
      widths = Styles.get_border_widths(styles)
      assert widths.top == 0
      assert widths.right == 1
      assert widths.bottom == 1
      assert widths.left == 1
    end

    test "hide bottom border" do
      styles = Styles.new(borderStyle: :single, borderBottom: false)
      widths = Styles.get_border_widths(styles)
      assert widths.top == 1
      assert widths.bottom == 0
    end

    test "hide left border" do
      styles = Styles.new(borderStyle: :single, borderLeft: false)
      widths = Styles.get_border_widths(styles)
      assert widths.left == 0
      assert widths.right == 1
    end

    test "hide right border" do
      styles = Styles.new(borderStyle: :single, borderRight: false)
      widths = Styles.get_border_widths(styles)
      assert widths.right == 0
      assert widths.left == 1
    end

    test "hide top and bottom borders" do
      styles = Styles.new(borderStyle: :single, borderTop: false, borderBottom: false)
      widths = Styles.get_border_widths(styles)
      assert widths.top == 0
      assert widths.bottom == 0
      assert widths.left == 1
      assert widths.right == 1
    end

    test "hide left and right borders" do
      styles = Styles.new(borderStyle: :single, borderLeft: false, borderRight: false)
      widths = Styles.get_border_widths(styles)
      assert widths.left == 0
      assert widths.right == 0
      assert widths.top == 1
      assert widths.bottom == 1
    end

    test "hide all borders" do
      styles =
        Styles.new(
          borderStyle: :single,
          borderTop: false,
          borderBottom: false,
          borderLeft: false,
          borderRight: false
        )

      widths = Styles.get_border_widths(styles)
      assert widths == %{top: 0, right: 0, bottom: 0, left: 0}
    end
  end

  describe "border colors" do
    test "border color is set" do
      styles = Styles.new(borderStyle: :single, borderColor: "green")
      assert styles.borderColor == "green"
    end

    test "individual border colors" do
      styles =
        Styles.new(
          borderStyle: :single,
          borderTopColor: "red",
          borderBottomColor: "blue",
          borderLeftColor: "green",
          borderRightColor: "yellow"
        )

      assert styles.borderTopColor == "red"
      assert styles.borderBottomColor == "blue"
      assert styles.borderLeftColor == "green"
      assert styles.borderRightColor == "yellow"
    end

    test "border dim color" do
      styles = Styles.new(borderStyle: :single, borderDimColor: true)
      assert styles.borderDimColor == true
    end

    test "individual border dim colors" do
      styles =
        Styles.new(
          borderStyle: :single,
          borderTopDimColor: true,
          borderBottomDimColor: true
        )

      assert styles.borderTopDimColor == true
      assert styles.borderBottomDimColor == true
    end
  end

  describe "custom border style" do
    test "custom border style object" do
      custom_style = %{
        top_left: "╔",
        top: "═",
        top_right: "╗",
        left: "║",
        right: "║",
        bottom_left: "╚",
        bottom: "═",
        bottom_right: "╝"
      }

      styles = Styles.new(borderStyle: custom_style)
      assert styles.borderStyle == custom_style
    end
  end

  describe "border with padding" do
    test "border with padding" do
      styles = Styles.new(borderStyle: :single, padding: 2)
      assert styles.borderStyle == :single
      assert styles.padding == 2
    end

    test "border with horizontal and vertical padding" do
      styles = Styles.new(borderStyle: :round, paddingX: 1, paddingY: 2)
      assert styles.paddingX == 1
      assert styles.paddingY == 2
    end
  end

  describe "border with margin" do
    test "border with margin" do
      styles = Styles.new(borderStyle: :single, margin: 1)
      assert styles.borderStyle == :single
      assert styles.margin == 1
    end
  end
end
