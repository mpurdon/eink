defmodule Eink.Layout.FlexDirectionTest do
  use ExUnit.Case, async: true

  import Eink.Components

  test "direction row" do
    {box_elem, _bg} =
      box(
        [flex_direction: :row],
        text([], "A"),
        text([], "B")
      )

    output = Eink.TestSupport.Renderer.render_to_string(box_elem)
    assert output == "AB"
  end

  test "direction row reverse" do
    {box_elem, _bg} =
      box(
        [flex_direction: :row_reverse, width: 4],
        text([], "A"),
        text([], "B")
      )

    output = Eink.TestSupport.Renderer.render_to_string(box_elem)
    assert output == "  BA"
  end

  test "direction column" do
    {box_elem, _bg} =
      box(
        [flex_direction: :column],
        text([], "A"),
        text([], "B")
      )

    output = Eink.TestSupport.Renderer.render_to_string(box_elem)
    assert output == "A\nB"
  end

  test "direction column reverse" do
    {box_elem, _bg} =
      box(
        [flex_direction: :column_reverse, height: 4],
        text([], "A"),
        text([], "B")
      )

    output = Eink.TestSupport.Renderer.render_to_string(box_elem)
    assert output == "\n\nB\nA"
  end

  test "does not squash text nodes when column direction is applied" do
    {box_elem, _bg} =
      box(
        [flex_direction: :column],
        text([], "A"),
        text([], "B")
      )

    output = Eink.TestSupport.Renderer.render_to_string(box_elem)
    assert output == "A\nB"
  end
end
