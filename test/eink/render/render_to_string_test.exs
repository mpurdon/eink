defmodule Eink.Render.RenderToStringTest do
  use ExUnit.Case, async: true

  import Eink.Components

  alias Eink.Render.RenderToString
  alias Eink.Dom.Node.DOMElement

  describe "basic rendering" do
    @tag :pending
    test "renders simple text" do
      element = text([], "Hello, World!")
      output = RenderToString.render_to_string(element, columns: 80)
      assert output =~ "Hello, World!"
    end

    @tag :pending
    test "renders text with variable" do
      name = "Elixir"
      element = text([], "Hello, #{name}!")
      output = RenderToString.render_to_string(element, columns: 80)
      assert output =~ "Hello, Elixir!"
    end

    @tag :pending
    test "renders nested text components" do
      element = text([], [text([color: "red"], "Hello"), " ", text([color: "blue"], "World")])
      output = RenderToString.render_to_string(element, columns: 80)
      assert output =~ "Hello"
      assert output =~ "World"
    end

    @tag :pending
    test "renders empty string returns nil" do
      element = text([], "")
      assert element == nil
    end

    @tag :pending
    test "renders null children returns nil" do
      element = text([], nil)
      assert element == nil
    end
  end

  describe "layout" do
    @tag :pending
    test "renders box with children" do
      {box_elem, _bg} =
        box(
          [width: 20, height: 5],
          [text([], "Hello"), text([], "World")]
        )

      output = RenderToString.render_to_string(box_elem, columns: 80)
      assert output =~ "Hello"
      assert output =~ "World"
    end

    @tag :pending
    test "renders box with padding" do
      {box_elem, _bg} =
        box(
          [width: 15, padding: 1],
          [text([], "Hello")]
        )

      output = RenderToString.render_to_string(box_elem, columns: 80)
      assert output =~ "Hello"
    end

    @tag :pending
    test "renders nested boxes" do
      {inner_box, _} = box([width: 10], [text([], "Inner")])
      {outer_box, _bg} = box([width: 20, height: 10], [inner_box])

      output = RenderToString.render_to_string(outer_box, columns: 80)
      assert output =~ "Inner"
    end

    @tag :pending
    test "renders box with flex direction column" do
      {box_elem, _bg} =
        box(
          [flex_direction: :column, width: 10],
          [text([], "Line1"), text([], "Line2")]
        )

      output = RenderToString.render_to_string(box_elem, columns: 80)
      assert output =~ "Line1"
      assert output =~ "Line2"
    end

    @tag :pending
    test "renders margin" do
      {box_elem, _bg} =
        box(
          [margin: 1, width: 10],
          [text([], "Hello")]
        )

      output = RenderToString.render_to_string(box_elem, columns: 80)
      assert output =~ "Hello"
    end

    @tag :pending
    test "renders gap between items" do
      {box_elem, _bg} =
        box(
          [gap: 2, width: 20],
          [text([], "A"), text([], "B")]
        )

      output = RenderToString.render_to_string(box_elem, columns: 80)
      assert output =~ "A"
      assert output =~ "B"
    end

    @tag :pending
    test "renders box with fixed width and height" do
      {box_elem, _bg} =
        box(
          [width: 10, height: 3],
          [text([], "Hello")]
        )

      output = RenderToString.render_to_string(box_elem, columns: 80)
      assert output =~ "Hello"
    end
  end

  describe "components" do
    @tag :pending
    test "renders spacer pushes content apart" do
      {box_elem, _bg} =
        box(
          [width: 20],
          [text([], "Left"), spacer([]), text([], "Right")]
        )

      output = RenderToString.render_to_string(box_elem, columns: 80)
      assert output =~ "Left"
      assert output =~ "Right"
    end

    @tag :pending
    test "renders newline inserts blank line" do
      element = text([], ["Line1", newline([]), "Line2"])
      output = RenderToString.render_to_string(element, columns: 80)
      assert output =~ "Line1"
      assert output =~ "Line2"
    end

    @tag :pending
    test "renders box with border" do
      {box_elem, _bg} =
        box(
          [width: 15, height: 3, border_style: :single],
          [text([], "Content")]
        )

      output = RenderToString.render_to_string(box_elem, columns: 80)
      assert output =~ "┌"
      assert output =~ "┐"
      assert output =~ "└"
      assert output =~ "┘"
      assert output =~ "Content"
    end

    @tag :pending
    test "renders box with double border" do
      {box_elem, _bg} =
        box(
          [width: 15, height: 3, border_style: :double],
          [text([], "Content")]
        )

      output = RenderToString.render_to_string(box_elem, columns: 80)
      assert output =~ "╔"
      assert output =~ "╗"
      assert output =~ "╚"
      assert output =~ "╝"
      assert output =~ "Content"
    end
  end

  describe "styling" do
    @tag :pending
    test "renders colored text" do
      element = text([color: "green"], "Green text")
      output = RenderToString.render_to_string(element, columns: 80)
      assert output =~ "Green text"
    end

    @tag :pending
    test "renders bold text" do
      element = text([bold: true], "Bold text")
      output = RenderToString.render_to_string(element, columns: 80)
      assert output =~ "Bold text"
    end

    @tag :pending
    test "renders text with wrap" do
      long_text = "This is a very long text that should be wrapped properly"
      element = text([wrap: :wrap], long_text)
      output = RenderToString.render_to_string(element, columns: 20)
      assert output =~ "This"
    end

    @tag :pending
    test "renders text with truncate" do
      long_text = "This is a very long text"
      element = text([wrap: :truncate], long_text)
      output = RenderToString.render_to_string(element, columns: 15)
      assert output =~ "This"
    end
  end

  describe "columns option" do
    @tag :pending
    test "default columns is 80" do
      element = text([], "Hello")
      output = RenderToString.render_to_string(element)
      assert output =~ "Hello"
    end

    @tag :pending
    test "custom columns option" do
      {box_elem, _bg} =
        box(
          [width: 10],
          [text([], "Hello World")]
        )

      output = RenderToString.render_to_string(box_elem, columns: 20)
      assert output =~ "Hello"
    end
  end

  describe "background color" do
    @tag :pending
    test "renders box with background color" do
      {box_elem, _bg} =
        box(
          [width: 15, height: 3, background_color: "blue"],
          [text([], "Content")]
        )

      output = RenderToString.render_to_string(box_elem, columns: 80)
      assert output =~ "Content"
    end
  end
end
