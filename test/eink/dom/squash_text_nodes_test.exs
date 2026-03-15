defmodule Eink.Dom.SquashTextNodesTest do
  use ExUnit.Case, async: true

  alias Eink.Dom.Dom
  alias Eink.Dom.SquashTextNodes

  describe "squash_text_nodes/1" do
    test "returns empty string for empty element" do
      element = Dom.create_node(:ink_text)

      assert SquashTextNodes.squash_text_nodes(element) == ""
    end

    test "returns text value from single text node" do
      element = Dom.create_node(:ink_text)
      text_node = Dom.create_text_node("Hello, World!")
      element = Dom.append_child_node(element, text_node)

      assert SquashTextNodes.squash_text_nodes(element) == "Hello, World!"
    end

    test "concatenates multiple text nodes" do
      element = Dom.create_node(:ink_text)
      element = Dom.append_child_node(element, Dom.create_text_node("Hello"))
      element = Dom.append_child_node(element, Dom.create_text_node(" "))
      element = Dom.append_child_node(element, Dom.create_text_node("World"))

      assert SquashTextNodes.squash_text_nodes(element) == "Hello World"
    end

    test "concatenates nested text elements" do
      root = Dom.create_node(:ink_text)
      child1 = Dom.create_node(:ink_text)
      child1 = Dom.append_child_node(child1, Dom.create_text_node("Hello"))
      child2 = Dom.create_node(:ink_text)
      child2 = Dom.append_child_node(child2, Dom.create_text_node("World"))

      root = Dom.append_child_node(root, child1)
      root = Dom.append_child_node(root, Dom.create_text_node(" "))
      root = Dom.append_child_node(root, child2)

      assert SquashTextNodes.squash_text_nodes(root) == "Hello World"
    end

    test "handles virtual-text elements" do
      root = Dom.create_node(:ink_text)
      child = Dom.create_node(:ink_virtual_text)
      child = Dom.append_child_node(child, Dom.create_text_node("nested"))

      root = Dom.append_child_node(root, child)

      assert SquashTextNodes.squash_text_nodes(root) == "nested"
    end

    test "applies internal_transform function on child elements" do
      root = Dom.create_node(:ink_text)
      child = Dom.create_node(:ink_text)
      child = %{child | internal_transform: fn text, _index -> String.upcase(text) end}
      child = Dom.append_child_node(child, Dom.create_text_node("hello"))

      root = Dom.append_child_node(root, child)

      assert SquashTextNodes.squash_text_nodes(root) == "HELLO"
    end

    test "passes index to internal_transform function" do
      root = Dom.create_node(:ink_text)

      child1 = Dom.create_node(:ink_text)
      child1 = %{child1 | internal_transform: fn text, index -> "#{index}:#{text}" end}
      child1 = Dom.append_child_node(child1, Dom.create_text_node("first"))

      child2 = Dom.create_node(:ink_text)
      child2 = %{child2 | internal_transform: fn text, index -> "#{index}:#{text}" end}
      child2 = Dom.append_child_node(child2, Dom.create_text_node("second"))

      root = Dom.append_child_node(root, child1)
      root = Dom.append_child_node(root, child2)

      assert SquashTextNodes.squash_text_nodes(root) == "0:first1:second"
    end

    test "sanitizes ANSI escape sequences" do
      root = Dom.create_node(:ink_text)
      root = Dom.append_child_node(root, Dom.create_text_node("\x1B[31mRed\x1B[0m"))

      result = SquashTextNodes.squash_text_nodes(root)

      assert result == "\x1B[31mRed\x1B[0m"
    end

    test "strips non-SGR ANSI sequences" do
      root = Dom.create_node(:ink_text)
      root = Dom.append_child_node(root, Dom.create_text_node("\x1B[2JClear\x1B[H"))

      result = SquashTextNodes.squash_text_nodes(root)

      assert result == "Clear"
    end

    test "ignores box elements" do
      root = Dom.create_node(:ink_text)
      box = Dom.create_node(:ink_box)
      box = Dom.append_child_node(box, Dom.create_text_node("ignored"))

      root = Dom.append_child_node(root, box)
      root = Dom.append_child_node(root, Dom.create_text_node("visible"))

      assert SquashTextNodes.squash_text_nodes(root) == "visible"
    end

    test "handles deeply nested structure" do
      root = Dom.create_node(:ink_text)

      level1 = Dom.create_node(:ink_text)
      level2 = Dom.create_node(:ink_text)
      level3 = Dom.create_node(:ink_virtual_text)

      level3 = Dom.append_child_node(level3, Dom.create_text_node("deep"))
      level2 = Dom.append_child_node(level2, level3)
      level2 = Dom.append_child_node(level2, Dom.create_text_node(" "))
      level1 = Dom.append_child_node(level1, level2)
      level1 = Dom.append_child_node(level1, Dom.create_text_node("world"))

      root = Dom.append_child_node(root, Dom.create_text_node("Hello "))
      root = Dom.append_child_node(root, level1)

      assert SquashTextNodes.squash_text_nodes(root) == "Hello deep world"
    end
  end
end
