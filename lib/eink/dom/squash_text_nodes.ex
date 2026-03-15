defmodule Eink.Dom.SquashTextNodes do
  @moduledoc """
  Recursively concatenates text content from DOMElement tree.

  Squashing text nodes allows combining multiple text nodes into one and writing
  to output only once. For example, `<Text>hello{' '}world</Text>` is actually 3 text nodes,
  which would result in 3 writes to output.

  Also necessary for libraries like ink-link, which need to wrap all children at once,
  instead of wrapping 3 text nodes separately.

  Based on Ink's squash-text-nodes.ts
  """

  alias Eink.Dom.Node.{TextNode, DOMElement}
  alias Eink.Input.SanitizeAnsi

  @doc """
  Recursively concatenates text content from a DOMElement tree.

  Traverses child nodes, concatenating text values. Applies any
  internal_transform functions from child elements.

  Returns the concatenated and sanitized text string.
  """
  @spec squash_text_nodes(DOMElement.t()) :: String.t()
  def squash_text_nodes(%DOMElement{child_nodes: child_nodes}) do
    text =
      child_nodes
      |> Enum.with_index()
      |> Enum.reduce("", fn {child_node, index}, acc ->
        acc <> get_node_text(child_node, index)
      end)

    SanitizeAnsi.sanitize_ansi(text)
  end

  defp get_node_text(%TextNode{node_value: node_value}, _index) do
    node_value
  end

  defp get_node_text(%DOMElement{node_name: name} = element, index)
       when name in [:ink_text, :ink_virtual_text] do
    node_text = squash_text_nodes(element)

    case element.internal_transform do
      transform when is_function(transform, 2) ->
        transform.(node_text, index)

      _ ->
        node_text
    end
  end

  defp get_node_text(%DOMElement{}, _index), do: ""
  defp get_node_text(%TextNode{}, _index), do: ""
end
