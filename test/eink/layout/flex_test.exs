defmodule Eink.Layout.FlexTest do
  use ExUnit.Case, async: true

  import Eink.Components

  describe "flex grow" do
    test "grows equally" do
      {box_elem, _bg} =
        box(
          [width: 6],
          box([flex_grow: 1], text([], "A")),
          box([flex_grow: 1], text([], "B"))
        )

      output = Eink.TestSupport.Renderer.render_to_string(box_elem)
      assert output == "A  B"
    end

    test "grows one element" do
      {box_elem, _bg} =
        box(
          [width: 6],
          box([flex_grow: 1], text([], "A")),
          text([], "B")
        )

      output = Eink.TestSupport.Renderer.render_to_string(box_elem)
      assert output == "A    B"
    end
  end

  describe "flex shrink" do
    test "does not shrink when flexShrink is 0" do
      {box_elem, _bg} =
        box(
          [width: 16],
          box([flex_shrink: 0, width: 6], text([], "A")),
          box([flex_shrink: 0, width: 6], text([], "B")),
          box([width: 6], text([], "C"))
        )

      output = Eink.TestSupport.Renderer.render_to_string(box_elem)
      assert output == "A     B     C"
    end

    test "shrinks equally" do
      {box_elem, _bg} =
        box(
          [width: 10],
          box([flex_shrink: 1, width: 6], text([], "A")),
          box([flex_shrink: 1, width: 6], text([], "B")),
          text([], "C")
        )

      output = Eink.TestSupport.Renderer.render_to_string(box_elem)
      assert output == "A    B   C"
    end
  end

  describe "flex basis" do
    test "sets flex basis with row container" do
      {box_elem, _bg} =
        box(
          [width: 6],
          box([flex_basis: 3], text([], "A")),
          text([], "B")
        )

      output = Eink.TestSupport.Renderer.render_to_string(box_elem)
      assert output == "A  B"
    end

    test "sets flex basis in percent with row container" do
      {box_elem, _bg} =
        box(
          [width: 6],
          box([flex_basis: "50%"], text([], "A")),
          text([], "B")
        )

      output = Eink.TestSupport.Renderer.render_to_string(box_elem)
      assert output == "A  B"
    end

    test "sets flex basis with column container" do
      {box_elem, _bg} =
        box(
          [height: 6, flex_direction: :column],
          box([flex_basis: 3], text([], "A")),
          text([], "B")
        )

      output = Eink.TestSupport.Renderer.render_to_string(box_elem)
      assert output == "A\n\n\nB\n\n"
    end

    test "sets flex basis in percent with column container" do
      {box_elem, _bg} =
        box(
          [height: 6, flex_direction: :column],
          box([flex_basis: "50%"], text([], "A")),
          text([], "B")
        )

      output = Eink.TestSupport.Renderer.render_to_string(box_elem)
      assert output == "A\n\n\nB\n\n"
    end
  end
end
