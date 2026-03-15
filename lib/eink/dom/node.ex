defmodule Eink.Dom.Node do
  @moduledoc """
  DOM node types for Eink's virtual DOM.

  Based on Ink's dom.ts - provides DOMElement and TextNode types that represent
  the virtual DOM tree structure used for rendering.

  ## Node Names

  - `:ink_root` - Root container element
  - `:ink_box` - Box container (like `<div>`)
  - `:ink_text` - Text container
  - `:ink_virtual_text` - Virtual text wrapper

  ## Text Nodes

  - `:text` - Text content nodes (nodeName '#text')
  """

  alias Eink.Styles

  @type text_name :: :text
  @type element_name :: :ink_root | :ink_box | :ink_text | :ink_virtual_text
  @type node_name :: element_name() | text_name()

  @type accessibility_role ::
          :button
          | :checkbox
          | :combobox
          | :list
          | :listbox
          | :listitem
          | :menu
          | :menuitem
          | :option
          | :progressbar
          | :radio
          | :radiogroup
          | :tab
          | :tablist
          | :table
          | :textbox
          | :timer
          | :toolbar

  @type accessibility_state :: %{
          busy: boolean() | nil,
          checked: boolean() | nil,
          disabled: boolean() | nil,
          expanded: boolean() | nil,
          multiline: boolean() | nil,
          multiselectable: boolean() | nil,
          readonly: boolean() | nil,
          required: boolean() | nil,
          selected: boolean() | nil
        }

  @type accessibility :: %{
          role: accessibility_role() | nil,
          state: accessibility_state() | nil
        }

  @type output_transform :: (String.t(), non_neg_integer() -> String.t())

  @type layout_listener :: (-> :ok)

  @type dom_node_attribute :: boolean() | String.t() | number()

  @type yoga_node :: reference() | nil

  @type t :: text_node() | dom_element()

  @type text_node :: %__MODULE__.TextNode{
          node_name: text_name(),
          node_value: String.t(),
          parent_node: dom_element() | nil,
          yoga_node: nil,
          style: Styles.t(),
          internal_static: boolean() | nil
        }

  @type dom_element :: %__MODULE__.DOMElement{
          node_name: element_name(),
          attributes: %{String.t() => dom_node_attribute()},
          child_nodes: [t()],
          parent_node: dom_element() | nil,
          yoga_node: yoga_node(),
          style: Styles.t(),
          internal_static: boolean() | nil,
          internal_transform: output_transform() | nil,
          internal_accessibility: accessibility() | nil,
          is_static_dirty: boolean() | nil,
          static_node: dom_element() | nil,
          on_compute_layout: (-> :ok) | nil,
          on_render: (-> :ok) | nil,
          on_immediate_render: (-> :ok) | nil,
          internal_layout_listeners: MapSet.t(layout_listener()) | nil
        }

  defmodule TextNode do
    @moduledoc """
    Text node in the virtual DOM.

    Represents a text content node with nodeName '#text'.
    Text nodes contain string content and are always leaf nodes.
    """
    defstruct node_name: :text,
              node_value: "",
              parent_node: nil,
              yoga_node: nil,
              style: %Eink.Styles{},
              internal_static: nil
  end

  defmodule DOMElement do
    @moduledoc """
    Element node in the virtual DOM.

    Represents container elements like Box, Text, etc.
    DOMElements can have children and participate in flexbox layout.
    """
    alias Eink.Dom.Node

    defstruct node_name: :ink_box,
              attributes: %{},
              child_nodes: [],
              parent_node: nil,
              yoga_node: nil,
              style: %Eink.Styles{},
              internal_static: nil,
              internal_transform: nil,
              internal_accessibility: nil,
              is_static_dirty: nil,
              static_node: nil,
              on_compute_layout: nil,
              on_render: nil,
              on_immediate_render: nil,
              internal_layout_listeners: nil

    @type t :: Node.dom_element()
  end
end
