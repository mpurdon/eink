defmodule Eink.Styles.StylesTest do
  use ExUnit.Case, async: true

  alias Eink.Styles

  describe "new/1" do
    test "creates empty styles" do
      styles = Styles.new()
      assert styles.textWrap == nil
      assert styles.position == nil
    end

    test "creates styles from keyword list" do
      styles = Styles.new(margin: 1, padding: 2)
      assert styles.margin == 1
      assert styles.padding == 2
    end

    test "creates styles from map" do
      styles = Styles.new(%{margin: 1, padding: 2})
      assert styles.margin == 1
      assert styles.padding == 2
    end
  end

  describe "merge/2" do
    test "merges styles" do
      base = Styles.new(margin: 1)
      override = Styles.new(margin: 2, padding: 3)
      merged = Styles.merge(base, override)
      assert merged.margin == 2
      assert merged.padding == 3
    end

    test "merges with map" do
      base = Styles.new(margin: 1)
      merged = Styles.merge(base, %{margin: 2, padding: 3})
      assert merged.margin == 2
      assert merged.padding == 3
    end
  end

  describe "has_border?/1" do
    test "returns false for nil border" do
      styles = Styles.new()
      refute Styles.has_border?(styles)
    end

    test "returns false for none border" do
      styles = Styles.new(borderStyle: :none)
      refute Styles.has_border?(styles)
    end

    test "returns true for single border" do
      styles = Styles.new(borderStyle: :single)
      assert Styles.has_border?(styles)
    end

    test "returns true for round border" do
      styles = Styles.new(borderStyle: :round)
      assert Styles.has_border?(styles)
    end
  end

  describe "get_border_widths/1" do
    test "returns zeros for no border" do
      styles = Styles.new()
      widths = Styles.get_border_widths(styles)
      assert widths == %{top: 0, right: 0, bottom: 0, left: 0}
    end

    test "returns ones for full border" do
      styles = Styles.new(borderStyle: :single)
      widths = Styles.get_border_widths(styles)
      assert widths == %{top: 1, right: 1, bottom: 1, left: 1}
    end

    test "respects borderTop false" do
      styles = Styles.new(borderStyle: :single, borderTop: false)
      widths = Styles.get_border_widths(styles)
      assert widths.top == 0
      assert widths.bottom == 1
    end

    test "respects all border sides false" do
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

  describe "hidden?/1" do
    test "returns true for display none" do
      styles = Styles.new(display: :none)
      assert Styles.hidden?(styles)
    end

    test "returns false for display flex" do
      styles = Styles.new(display: :flex)
      refute Styles.hidden?(styles)
    end

    test "returns false for no display" do
      styles = Styles.new()
      refute Styles.hidden?(styles)
    end
  end

  describe "get_margin/1" do
    test "gets margin from all sides" do
      styles = Styles.new(margin: 2)
      margins = Styles.get_margin(styles)
      assert margins == %{top: 2, right: 2, bottom: 2, left: 2}
    end

    test "gets margin from X and Y" do
      styles = Styles.new(marginX: 1, marginY: 2)
      margins = Styles.get_margin(styles)
      assert margins == %{top: 2, right: 1, bottom: 2, left: 1}
    end

    test "gets margin from individual sides" do
      styles = Styles.new(marginTop: 1, marginRight: 2, marginBottom: 3, marginLeft: 4)
      margins = Styles.get_margin(styles)
      assert margins == %{top: 1, right: 2, bottom: 3, left: 4}
    end

    test "individual sides override X/Y" do
      styles = Styles.new(margin: 1, marginX: 2, marginY: 3, marginTop: 4)
      margins = Styles.get_margin(styles)
      assert margins == %{top: 4, right: 2, bottom: 3, left: 2}
    end
  end

  describe "get_padding/1" do
    test "gets padding from all sides" do
      styles = Styles.new(padding: 2)
      padding = Styles.get_padding(styles)
      assert padding == %{top: 2, right: 2, bottom: 2, left: 2}
    end

    test "gets padding from X and Y" do
      styles = Styles.new(paddingX: 1, paddingY: 2)
      padding = Styles.get_padding(styles)
      assert padding == %{top: 2, right: 1, bottom: 2, left: 1}
    end
  end

  describe "parse_dimension/1" do
    test "parses number as point" do
      assert Styles.parse_dimension(100) == {:point, 100}
    end

    test "parses percentage string" do
      assert Styles.parse_dimension("50%") == {:percent, 50.0}
    end

    test "parses nil as nil" do
      assert Styles.parse_dimension(nil) == nil
    end
  end

  describe "flex_direction_to_yoga/1" do
    test "converts row" do
      assert Styles.flex_direction_to_yoga(:row) == :row
    end

    test "converts column" do
      assert Styles.flex_direction_to_yoga(:column) == :column
    end

    test "converts row-reverse" do
      assert Styles.flex_direction_to_yoga(:row_reverse) == :row_reverse
    end

    test "nil defaults to row" do
      assert Styles.flex_direction_to_yoga(nil) == :row
    end
  end

  describe "align_items_to_yoga/1" do
    test "converts flex_start" do
      assert Styles.align_items_to_yoga(:flex_start) == :flex_start
    end

    test "converts center" do
      assert Styles.align_items_to_yoga(:center) == :center
    end

    test "nil defaults to stretch" do
      assert Styles.align_items_to_yoga(nil) == :stretch
    end
  end

  describe "justify_content_to_yoga/1" do
    test "converts flex_start" do
      assert Styles.justify_content_to_yoga(:flex_start) == :flex_start
    end

    test "converts center" do
      assert Styles.justify_content_to_yoga(:center) == :center
    end

    test "converts space_between" do
      assert Styles.justify_content_to_yoga(:space_between) == :space_between
    end

    test "nil defaults to flex_start" do
      assert Styles.justify_content_to_yoga(nil) == :flex_start
    end
  end

  describe "total_horizontal_padding/1" do
    test "sums left and right padding" do
      styles = Styles.new(paddingLeft: 2, paddingRight: 3)
      assert Styles.total_horizontal_padding(styles) == 5
    end

    test "uses paddingX when sides not specified" do
      styles = Styles.new(paddingX: 2)
      assert Styles.total_horizontal_padding(styles) == 4
    end

    test "uses padding when X not specified" do
      styles = Styles.new(padding: 2)
      assert Styles.total_horizontal_padding(styles) == 4
    end
  end

  describe "total_vertical_padding/1" do
    test "sums top and bottom padding" do
      styles = Styles.new(paddingTop: 2, paddingBottom: 3)
      assert Styles.total_vertical_padding(styles) == 5
    end
  end

  describe "total_horizontal_margin/1" do
    test "sums left and right margin" do
      styles = Styles.new(marginLeft: 2, marginRight: 3)
      assert Styles.total_horizontal_margin(styles) == 5
    end
  end

  describe "total_vertical_margin/1" do
    test "sums top and bottom margin" do
      styles = Styles.new(marginTop: 2, marginBottom: 3)
      assert Styles.total_vertical_margin(styles) == 5
    end
  end
end
