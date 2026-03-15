defmodule Eink.Components.ComponentsTest do
  use ExUnit.Case, async: true

  import Eink.Components

  alias Eink.Dom.Node.{TextNode, DOMElement}

  describe "text rendering" do
    test "renders simple text" do
      %DOMElement{node_name: :ink_text, child_nodes: [%TextNode{node_value: "Hello"}]} =
        text([], "Hello")
    end

    test "renders text with variable" do
      name = "World"

      %DOMElement{child_nodes: [%TextNode{node_value: value}]} =
        text([], "Hello, #{name}")

      assert value =~ "Hello, World"
    end

    test "renders multiple text nodes" do
      %DOMElement{child_nodes: children} =
        text([], ["Hello", " ", "World"])

      assert length(children) == 3
    end

    test "renders text with nested component" do
      %DOMElement{child_nodes: [nested, %TextNode{node_value: " World"}]} =
        text([], [text([color: "red"], "Hello"), " World"])

      assert %DOMElement{node_name: :ink_text} = nested
    end

    test "ignores empty text node" do
      result = text([], ["", nil, ""])
      assert result == nil
    end

    test "renders single empty text node" do
      result = text([], ["Hello"])
      assert %DOMElement{} = result
    end

    test "renders number as text" do
      %DOMElement{child_nodes: [%TextNode{node_value: "42"}]} =
        text([], 42)
    end
  end

  describe "Box component" do
    test "creates box with default styles" do
      {box, _bg} = box([], [])

      assert %DOMElement{node_name: :ink_box} = box
      assert box.style.flexWrap == :nowrap
      assert box.style.flexDirection == :row
      assert box.style.flexShrink == 1
    end

    test "creates box with children" do
      {box, _bg} =
        box([], [
          text([], "Hello"),
          text([], "World")
        ])

      assert length(box.child_nodes) == 2
    end

    test "creates box with custom styles" do
      {box, _bg} = box([flex_direction: :column, padding: 2], [])

      assert box.style.flexDirection == :column
      assert box.style.padding == 2
    end

    test "creates box with margin shorthand" do
      {box, _bg} = box([margin: 1, margin_x: 2], [])

      assert box.style.margin == 1
      assert box.style.marginX == 2
    end

    test "creates box with background color" do
      {_box, bg_color} = box([background_color: "blue"], [])

      assert bg_color == "blue"
    end

    test "creates box with border styles" do
      {box, _bg} = box([border_style: :single, border_color: "red"], [])

      assert box.style.borderStyle == :single
      assert box.style.borderColor == "red"
    end

    test "creates box with overflow hidden" do
      {box, _bg} = box([overflow: :hidden], [])

      assert box.style.overflowX == :hidden
      assert box.style.overflowY == :hidden
    end

    test "creates box with separate overflow x and y" do
      {box, _bg} = box([overflow_x: :hidden, overflow_y: :visible], [])

      assert box.style.overflowX == :hidden
      assert box.style.overflowY == :visible
    end
  end

  describe "aria props" do
    test "box with aria-label" do
      {box, _bg} = box([aria_label: "Test label"], [])

      assert Map.get(box.attributes, "aria-label") == "Test label"
    end

    test "box with aria-hidden" do
      {box, _bg} = box([aria_hidden: true], [])

      assert Map.get(box.attributes, "aria-hidden") == true
    end

    test "box with aria-role" do
      {box, _bg} = box([aria_role: :button], [])

      assert box.internal_accessibility.role == :button
    end

    test "box with aria-state" do
      {box, _bg} = box([aria_state: %{checked: true, disabled: false}], [])

      assert box.internal_accessibility.state.checked == true
    end
  end

  describe "Newline component" do
    test "renders newline with default count" do
      %TextNode{node_value: value} = newline([])

      assert value == "\n"
    end

    test "renders multiple newlines" do
      %TextNode{node_value: value} = newline(count: 3)

      assert value == "\n\n\n"
    end

    test "renders at least one newline" do
      %TextNode{node_value: value} = newline(count: 0)

      assert value == "\n"
    end
  end

  describe "Spacer component" do
    test "creates spacer with default flex grow" do
      %DOMElement{node_name: :ink_box, style: %{flexGrow: 1}} =
        spacer([])
    end

    test "creates spacer with custom flex grow" do
      %DOMElement{node_name: :ink_box, style: %{flexGrow: 2}} =
        spacer(flex_grow: 2)
    end
  end

  describe "Transform component" do
    test "transforms children with index" do
      transform_fn = fn text, _index -> String.upcase(text) end

      %DOMElement{node_name: :ink_text, internal_transform: tf} =
        transform([transform: transform_fn], "hello")

      assert tf.("hello", 0) == "HELLO"
    end

    test "returns nil for empty children" do
      result = transform([], nil)
      assert result == nil
    end

    test "returns nil for nil children" do
      result = transform([], [])
      assert result == nil
    end

    test "transform with accessibility label" do
      transform_fn = fn text, _index -> text end

      %DOMElement{attributes: attrs} =
        transform([transform: transform_fn, accessibility_label: "Screen reader text"], "Hello")

      assert Map.get(attrs, "aria-label") == "Screen reader text"
    end
  end

  describe "Static component" do
    test "renders static output items" do
      items = ["Item 1", "Item 2", "Item 3"]

      %DOMElement{
        node_name: :ink_box,
        internal_static: true,
        style: %{position: :absolute, flexDirection: :column},
        child_nodes: children
      } = static([items: items], fn item, _index -> text([], item) end)

      assert length(children) == 3
    end

    test "static with custom style" do
      %DOMElement{style: %{padding: 5}} =
        static([items: ["a"], style: [padding: 5]], fn item, _index -> text([], item) end)
    end

    test "static filters nil children" do
      items = ["Item 1", nil, "Item 2"]

      %DOMElement{child_nodes: children} =
        static([items: items], fn item, _index ->
          if item == nil, do: nil, else: text([], item)
        end)

      assert length(children) == 2
    end
  end

  describe "component composition" do
    test "nested box structure" do
      {outer, _} =
        box([flex_direction: :column], [
          {inner, _} =
            box([flex_direction: :row], [
              text([], "Left"),
              spacer([]),
              text([], "Right")
            ])
        ])

      assert outer.style.flexDirection == :column
      assert inner.style.flexDirection == :row
      assert length(inner.child_nodes) == 3
    end

    test "text inside box" do
      {box, _} =
        box([], [
          text([color: "red"], "Colored text")
        ])

      [%DOMElement{node_name: :ink_text}] = box.child_nodes
    end

    test "newlines inside text" do
      result =
        text([], [
          "Line 1",
          newline([]),
          "Line 2"
        ])

      %DOMElement{child_nodes: children} = result
      assert length(children) == 3
    end

    test "complex nested structure" do
      {container, _} =
        box([width: 80, height: 24, flex_direction: :column], [
          {header, _} =
            box([flex_direction: :row, padding: 1], [
              text([bold: true], "Header"),
              spacer([]),
              text([], "Right")
            ]),
          {body, _} =
            box([flex_grow: 1], [
              text([], "Body content")
            ])
        ])

      assert length(container.child_nodes) == 2
      assert header.style.padding == 1
      assert body.style.flexGrow == 1
    end
  end

  describe "function children" do
    test "box with function children" do
      {box, _} =
        box([], fn ->
          [text([], "Hello")]
        end)

      assert length(box.child_nodes) == 1
    end

    test "text with function children" do
      %DOMElement{child_nodes: children} =
        text([], fn ->
          ["Hello", " ", "World"]
        end)

      assert length(children) == 3
    end
  end
end
