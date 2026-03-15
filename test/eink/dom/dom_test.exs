defmodule Eink.Dom.DomTest do
  use ExUnit.Case, async: true

  alias Eink.Dom.Dom
  alias Eink.Dom.Node.{DOMElement, TextNode}
  alias Eink.Styles

  describe "create_node/1" do
    test "creates ink-root element" do
      node = Dom.create_node(:ink_root)

      assert %DOMElement{} = node
      assert node.node_name == :ink_root
      assert node.attributes == %{}
      assert node.child_nodes == []
      assert node.parent_node == nil
      assert node.style == %Styles{}
      assert node.yoga_node != nil
    end

    test "creates ink-box element" do
      node = Dom.create_node(:ink_box)

      assert %DOMElement{} = node
      assert node.node_name == :ink_box
      assert node.yoga_node != nil
    end

    test "creates ink-text element" do
      node = Dom.create_node(:ink_text)

      assert %DOMElement{} = node
      assert node.node_name == :ink_text
      assert node.yoga_node != nil
    end

    test "creates ink-virtual-text element without yoga node" do
      node = Dom.create_node(:ink_virtual_text)

      assert %DOMElement{} = node
      assert node.node_name == :ink_virtual_text
      assert node.yoga_node == nil
    end
  end

  describe "create_text_node/1" do
    test "creates text node with value" do
      node = Dom.create_text_node("Hello, World!")

      assert %TextNode{} = node
      assert node.node_name == :text
      assert node.node_value == "Hello, World!"
      assert node.parent_node == nil
      assert node.yoga_node == nil
      assert node.style == %Styles{}
    end

    test "creates text node with empty string" do
      node = Dom.create_text_node("")

      assert %TextNode{} = node
      assert node.node_value == ""
    end
  end

  describe "append_child_node/2" do
    test "appends child to parent" do
      parent = Dom.create_node(:ink_box)
      child = Dom.create_node(:ink_text)

      updated_parent = Dom.append_child_node(parent, child)

      assert length(updated_parent.child_nodes) == 1
      [first_child] = updated_parent.child_nodes
      assert first_child.node_name == :ink_text
      assert first_child.parent_node.node_name == :ink_box
    end

    test "appends text node to parent" do
      parent = Dom.create_node(:ink_text)
      child = Dom.create_text_node("Hello")

      updated_parent = Dom.append_child_node(parent, child)

      assert length(updated_parent.child_nodes) == 1
      [updated_child] = updated_parent.child_nodes
      assert %TextNode{} = updated_child
      assert updated_child.node_value == "Hello"
      assert updated_child.parent_node != nil
    end

    test "appends multiple children in order" do
      parent = Dom.create_node(:ink_box)
      child1 = Dom.create_node(:ink_text)
      child2 = Dom.create_text_node("text")
      child3 = Dom.create_node(:ink_text)

      parent = Dom.append_child_node(parent, child1)
      parent = Dom.append_child_node(parent, child2)
      parent = Dom.append_child_node(parent, child3)

      assert length(parent.child_nodes) == 3
      [first, second, third] = parent.child_nodes
      assert first.node_name == :ink_text
      assert %TextNode{} = second
      assert second.node_value == "text"
      assert third.node_name == :ink_text
    end

    test "removes child from previous parent before appending" do
      parent1 = Dom.create_node(:ink_box)
      parent2 = Dom.create_node(:ink_box)
      child = Dom.create_node(:ink_text)

      parent1 = Dom.append_child_node(parent1, child)
      assert length(parent1.child_nodes) == 1

      parent2 = Dom.append_child_node(parent2, child)

      assert length(parent2.child_nodes) == 1
    end
  end

  describe "insert_before_node/3" do
    test "inserts node before reference child" do
      parent = Dom.create_node(:ink_box)
      child1 = Dom.create_node(:ink_text)
      child2 = Dom.create_node(:ink_text)
      new_child = Dom.create_text_node("new")

      parent = Dom.append_child_node(parent, child1)
      parent = Dom.append_child_node(parent, child2)
      parent = Dom.insert_before_node(parent, new_child, child2)

      assert length(parent.child_nodes) == 3
      [first, second, third] = parent.child_nodes
      assert first.node_name == :ink_text
      assert %TextNode{} = second
      assert second.node_value == "new"
      assert third.node_name == :ink_text
    end

    test "appends at end if reference not found" do
      parent = Dom.create_node(:ink_box)
      other = Dom.create_node(:ink_text)
      new_child = Dom.create_text_node("new")

      parent = Dom.insert_before_node(parent, new_child, other)

      assert length(parent.child_nodes) == 1
      [first] = parent.child_nodes
      assert %TextNode{} = first
      assert first.node_value == "new"
    end
  end

  describe "remove_child_node/2" do
    test "removes child from parent" do
      parent = Dom.create_node(:ink_box)
      child = Dom.create_node(:ink_text)

      parent = Dom.append_child_node(parent, child)
      assert length(parent.child_nodes) == 1

      parent = Dom.remove_child_node(parent, child)
      assert parent.child_nodes == []
    end

    test "removes middle child" do
      parent = Dom.create_node(:ink_box)
      child1 = Dom.create_node(:ink_text)
      child2 = Dom.create_text_node("middle")
      child3 = Dom.create_node(:ink_text)

      parent = Dom.append_child_node(parent, child1)
      parent = Dom.append_child_node(parent, child2)
      parent = Dom.append_child_node(parent, child3)

      parent = Dom.remove_child_node(parent, child2)

      assert length(parent.child_nodes) == 2
      [first, second] = parent.child_nodes
      assert first.node_name == :ink_text
      assert second.node_name == :ink_text
    end
  end

  describe "set_attribute/3" do
    test "sets attribute on element" do
      element = Dom.create_node(:ink_box)

      element = Dom.set_attribute(element, "id", "my-box")

      assert element.attributes["id"] == "my-box"
    end

    test "overwrites existing attribute" do
      element = Dom.create_node(:ink_box)
      element = Dom.set_attribute(element, "id", "first")
      element = Dom.set_attribute(element, "id", "second")

      assert element.attributes["id"] == "second"
    end

    test "handles internal_accessibility attribute specially" do
      element = Dom.create_node(:ink_box)
      accessibility = %{role: :button, state: %{disabled: true}}

      element = Dom.set_attribute(element, "internal_accessibility", accessibility)

      assert element.internal_accessibility == accessibility
    end
  end

  describe "set_style/2" do
    test "sets styles on element" do
      element = Dom.create_node(:ink_box)
      styles = %Styles{width: 10, height: 5}

      element = Dom.set_style(element, styles)

      assert element.style.width == 10
      assert element.style.height == 5
    end

    test "sets nil styles to empty styles" do
      element = Dom.create_node(:ink_box)

      element = Dom.set_style(element, nil)

      assert element.style == %Styles{}
    end

    test "sets styles on text node" do
      node = Dom.create_text_node("hello")
      styles = %Styles{textWrap: :wrap}

      node = Dom.set_style(node, styles)

      assert node.style.textWrap == :wrap
    end
  end

  describe "set_text_node_value/2" do
    test "sets text value on text node" do
      node = Dom.create_text_node("original")

      node = Dom.set_text_node_value(node, "updated")

      assert node.node_value == "updated"
    end

    test "converts non-string values to string" do
      node = Dom.create_text_node("")

      node = Dom.set_text_node_value(node, 42)

      assert node.node_value == "42"
    end
  end

  describe "add_layout_listener/2" do
    test "adds listener to ink-root element" do
      root = Dom.create_node(:ink_root)
      called = :atomics.new(1, [])

      {root, _remove_fn} =
        Dom.add_layout_listener(root, fn ->
          :atomics.add(called, 1, 1)
        end)

      assert root.internal_layout_listeners != nil
      assert MapSet.size(root.internal_layout_listeners) == 1
    end

    test "returns remove function" do
      root = Dom.create_node(:ink_root)

      {_root, remove_fn} = Dom.add_layout_listener(root, fn -> :ok end)

      assert is_function(remove_fn, 0)
    end

    test "ignores non-root elements" do
      element = Dom.create_node(:ink_box)

      {element, remove_fn} = Dom.add_layout_listener(element, fn -> :ok end)

      assert element.internal_layout_listeners == nil
      assert remove_fn.() == :ok
    end
  end

  describe "emit_layout_listeners/1" do
    test "calls all listeners on root element" do
      root = Dom.create_node(:ink_root)
      called = :atomics.new(2, [])

      {root, _} = Dom.add_layout_listener(root, fn -> :atomics.add(called, 1, 1) end)
      {root, _} = Dom.add_layout_listener(root, fn -> :atomics.add(called, 2, 1) end)

      :ok = Dom.emit_layout_listeners(root)

      assert :atomics.get(called, 1) == 1
      assert :atomics.get(called, 2) == 1
    end

    test "handles root element with no listeners" do
      root = Dom.create_node(:ink_root)

      assert :ok = Dom.emit_layout_listeners(root)
    end

    test "ignores non-root elements" do
      element = Dom.create_node(:ink_box)

      assert :ok = Dom.emit_layout_listeners(element)
    end
  end
end
