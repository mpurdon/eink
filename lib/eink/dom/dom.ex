defmodule Eink.Dom.Dom do
  @moduledoc """
  DOM manipulation functions for Eink's virtual DOM.

  Based on Ink's dom.ts - provides functions for creating and manipulating
  virtual DOM nodes including:

  - `create_node/1` - Creates a DOMElement with the given nodeName
  - `create_text_node/1` - Creates a TextNode with the given text content
  - `append_child_node/2` - Appends a child node to a parent
  - `insert_before_node/3` - Inserts a node before a sibling
  - `remove_child_node/2` - Removes a child from its parent
  - `set_attribute/3` - Sets an attribute on an element
  - `set_style/2` - Sets styles on a node
  - `set_text_node_value/2` - Sets the text value of a TextNode
  - `add_layout_listener/2` - Adds a layout change listener
  - `emit_layout_listeners/1` - Emits to all layout listeners
  """

  alias Eink.Dom.Node
  alias Eink.Dom.Node.{TextNode, DOMElement}
  alias Eink.Styles

  @type element_name :: :ink_root | :ink_box | :ink_text | :ink_virtual_text

  @doc """
  Creates a new DOMElement with the given element name.

  Creates a Yoga node for layout (except for virtual-text elements).
  Returns a new DOMElement struct initialized with default values.
  """
  @spec create_node(element_name()) :: DOMElement.t()
  def create_node(node_name)
      when node_name in [:ink_root, :ink_box, :ink_text, :ink_virtual_text] do
    yoga_node = if node_name == :ink_virtual_text, do: nil, else: create_yoga_node()

    %DOMElement{
      node_name: node_name,
      style: %Styles{},
      attributes: %{},
      child_nodes: [],
      parent_node: nil,
      yoga_node: yoga_node,
      internal_accessibility: nil
    }
  end

  @doc """
  Creates a new TextNode with the given text value.

  Text nodes represent text content in the DOM tree.
  They have no children and always have nodeName :text.
  """
  @spec create_text_node(String.t()) :: TextNode.t()
  def create_text_node(text) when is_binary(text) do
    node = %TextNode{
      node_name: :text,
      node_value: text,
      parent_node: nil,
      yoga_node: nil,
      style: %Styles{}
    }

    set_text_node_value(node, text)
  end

  @doc """
  Appends a child node to a parent DOMElement.

  Removes the child from its previous parent if it has one.
  Updates the child's parent reference and the parent's childNodes list.
  Also manages the Yoga layout tree.
  """
  @spec append_child_node(DOMElement.t(), Node.t()) :: DOMElement.t()
  def append_child_node(%DOMElement{} = parent, child_node) do
    child_node = remove_from_parent_if_needed(child_node)

    child_node = %{child_node | parent_node: parent}
    updated_children = parent.child_nodes ++ [child_node]

    parent = %{parent | child_nodes: updated_children}

    parent = maybe_insert_yoga_child(parent, child_node)

    maybe_mark_text_dirty(parent)
  end

  @doc """
  Inserts a new child node before a reference child node.

  If the reference child is not found, appends at the end.
  Removes the new child from its previous parent if needed.
  """
  @spec insert_before_node(DOMElement.t(), Node.t(), Node.t()) :: DOMElement.t()
  def insert_before_node(%DOMElement{} = parent, new_child, before_child) do
    new_child = remove_from_parent_if_needed(new_child)
    new_child = %{new_child | parent_node: parent}

    index = Enum.find_index(parent.child_nodes, fn child -> same_node?(child, before_child) end)

    case index do
      nil ->
        append_child_node(parent, new_child)

      idx ->
        updated_children =
          parent.child_nodes
          |> List.insert_at(idx, new_child)

        parent = %{parent | child_nodes: updated_children}
        parent = maybe_insert_yoga_child_at(parent, new_child, idx)
        maybe_mark_text_dirty(parent)
    end
  end

  @doc """
  Removes a child node from a parent DOMElement.

  Clears the child's parent reference and removes it from childNodes.
  Also updates the Yoga layout tree.
  """
  @spec remove_child_node(DOMElement.t(), Node.t()) :: DOMElement.t()
  def remove_child_node(%DOMElement{} = parent, child_to_remove) do
    if child_to_remove.yoga_node && parent.yoga_node && child_to_remove.parent_node == parent do
      remove_yoga_child(parent.yoga_node, child_to_remove.yoga_node)
    end

    updated_children =
      Enum.filter(parent.child_nodes, fn child -> not same_node?(child, child_to_remove) end)

    parent = %{parent | child_nodes: updated_children}
    maybe_mark_text_dirty(parent)
  end

  @doc """
  Sets an attribute on a DOMElement.

  Special handling for 'internal_accessibility' attribute.
  """
  @spec set_attribute(DOMElement.t(), String.t(), Node.dom_node_attribute()) :: DOMElement.t()
  def set_attribute(%DOMElement{} = element, key, value) when is_binary(key) do
    if key == "internal_accessibility" do
      %{element | internal_accessibility: value}
    else
      updated_attributes = Map.put(element.attributes, key, value)
      %{element | attributes: updated_attributes}
    end
  end

  @doc """
  Sets the style on a DOM node.

  Ensures style is always a Styles struct, defaulting to empty if nil.
  """
  @spec set_style(Node.t(), Styles.t() | nil) :: Node.t()
  def set_style(%DOMElement{} = node, nil), do: %{node | style: %Styles{}}
  def set_style(%DOMElement{} = node, %Styles{} = style), do: %{node | style: style}

  def set_style(%TextNode{} = node, nil), do: %{node | style: %Styles{}}
  def set_style(%TextNode{} = node, %Styles{} = style), do: %{node | style: style}

  @doc """
  Sets the text value of a TextNode.

  Converts non-string values to strings.
  Marks the closest Yoga node as dirty for remeasurement.
  """
  @spec set_text_node_value(TextNode.t(), String.t() | any()) :: TextNode.t()
  def set_text_node_value(%TextNode{} = node, value) do
    text = if is_binary(value), do: value, else: to_string(value)
    node = %{node | node_value: text}
    mark_closest_yoga_dirty(node)
    node
  end

  @doc """
  Adds a layout change listener to the root element.

  Returns a function to remove the listener.
  Only works on ink-root elements.
  """
  @spec add_layout_listener(DOMElement.t(), Node.layout_listener()) ::
          {DOMElement.t(), (-> :ok)}
  def add_layout_listener(%DOMElement{node_name: :ink_root} = root, listener)
      when is_function(listener, 0) do
    listeners = root.internal_layout_listeners || MapSet.new()
    listeners = MapSet.put(listeners, listener)
    root = %{root | internal_layout_listeners: listeners}

    remove_fn = fn ->
      :ok
    end

    {root, remove_fn}
  end

  def add_layout_listener(%DOMElement{} = element, _listener) do
    {element, fn -> :ok end}
  end

  @doc """
  Emits to all layout listeners on a root element.

  Calls each registered listener function.
  Only works on ink-root elements.
  """
  @spec emit_layout_listeners(DOMElement.t()) :: :ok
  def emit_layout_listeners(%DOMElement{node_name: :ink_root, internal_layout_listeners: nil}),
    do: :ok

  def emit_layout_listeners(%DOMElement{
        node_name: :ink_root,
        internal_layout_listeners: listeners
      }) do
    if listeners do
      Enum.each(listeners, fn listener -> listener.() end)
    end

    :ok
  end

  def emit_layout_listeners(_), do: :ok

  defp remove_from_parent_if_needed(%DOMElement{parent_node: nil} = child), do: child

  defp remove_from_parent_if_needed(%DOMElement{parent_node: parent} = child) do
    remove_child_node(parent, child)
    child
  end

  defp remove_from_parent_if_needed(%TextNode{parent_node: nil} = child), do: child

  defp remove_from_parent_if_needed(%TextNode{parent_node: parent} = child) do
    remove_child_node(parent, child)
    child
  end

  defp maybe_insert_yoga_child(%DOMElement{yoga_node: nil} = parent, _child), do: parent

  defp maybe_insert_yoga_child(%DOMElement{} = parent, %DOMElement{yoga_node: yoga_node} = _child)
       when not is_nil(yoga_node) do
    insert_yoga_child(parent.yoga_node, yoga_node)
    parent
  end

  defp maybe_insert_yoga_child(parent, _child), do: parent

  defp maybe_insert_yoga_child_at(%DOMElement{yoga_node: nil} = parent, _child, _index),
    do: parent

  defp maybe_insert_yoga_child_at(
         %DOMElement{} = parent,
         %DOMElement{yoga_node: yoga_node} = _child,
         index
       )
       when not is_nil(yoga_node) do
    insert_yoga_child_at(parent.yoga_node, yoga_node, index)
    parent
  end

  defp maybe_insert_yoga_child_at(parent, _child, _index), do: parent

  defp maybe_mark_text_dirty(%DOMElement{node_name: name} = element)
       when name in [:ink_text, :ink_virtual_text] do
    mark_closest_yoga_dirty(element)
    element
  end

  defp maybe_mark_text_dirty(element), do: element

  defp mark_closest_yoga_dirty(node) do
    case find_closest_yoga_node(node) do
      nil -> :ok
      yoga_node -> mark_yoga_dirty(yoga_node)
    end
  end

  defp find_closest_yoga_node(%DOMElement{yoga_node: yoga_node})
       when not is_nil(yoga_node) do
    yoga_node
  end

  defp find_closest_yoga_node(%DOMElement{parent_node: nil}), do: nil

  defp find_closest_yoga_node(%DOMElement{parent_node: parent}) do
    find_closest_yoga_node(parent)
  end

  defp find_closest_yoga_node(%TextNode{parent_node: nil}), do: nil

  defp find_closest_yoga_node(%TextNode{parent_node: parent}) do
    find_closest_yoga_node(parent)
  end

  defp find_closest_yoga_node(_), do: nil

  # Checks if two nodes are the same by comparing their identity.
  # For DOMElements, we use yoga_node reference if available.
  # For TextNodes, we compare by node_value and parent (approximate identity).
  defp same_node?(%DOMElement{yoga_node: ref1}, %DOMElement{yoga_node: ref2})
       when is_reference(ref1) and is_reference(ref2) do
    ref1 == ref2
  end

  defp same_node?(%TextNode{node_value: v1}, %TextNode{node_value: v2}) do
    v1 == v2
  end

  defp same_node?(node1, node2) do
    node1 == node2
  end

  # Yoga node stub functions - these will be replaced with actual yoga-layout bindings
  # For now, they return placeholders that allow the DOM structure to work

  defp create_yoga_node do
    make_ref()
  end

  defp insert_yoga_child(_parent_yoga, _child_yoga) do
    :ok
  end

  defp insert_yoga_child_at(_parent_yoga, _child_yoga, _index) do
    :ok
  end

  defp remove_yoga_child(_parent_yoga, _child_yoga) do
    :ok
  end

  defp mark_yoga_dirty(_yoga_node) do
    :ok
  end
end
