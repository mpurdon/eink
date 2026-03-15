defmodule Eink.Render.RenderToString do
  @moduledoc """
  Render a component tree to a string.

  Unlike render/2, this function does not write to stdout, does not set up
  terminal event listeners, and returns the rendered output as a string.

  Useful for:
  - Generating documentation
  - Writing output to files
  - Testing
  - Any scenario where you need the rendered output without a terminal session

  Based on Ink's render-to-string.ts
  """

  alias Eink.Dom.Dom
  alias Eink.Dom.Node.{DOMElement, TextNode}
  alias Eink.Layout.Flex
  alias Eink.Output
  alias Eink.Render.RenderNodeToOutput

  @type render_options :: [
          columns: non_neg_integer(),
          rows: non_neg_integer()
        ]

  @doc """
  Renders an element tree to a string.

  Options:
  - `:columns` - terminal width in columns (default: 80)
  - `:rows` - terminal height in rows (default: 24)

  Returns the rendered string output.
  """
  @spec render_to_string(term(), render_options()) :: String.t()
  def render_to_string(element, opts \\ []) do
    columns = Keyword.get(opts, :columns, 80)
    rows = Keyword.get(opts, :rows, 24)

    element = extract_element(element)
    root_node = Dom.create_node(:ink_root)

    root_node = build_dom_tree(root_node, element)
    root_node = Flex.calculate_layout(root_node, columns, rows)
    root_node = emit_layout_listeners(root_node)

    output = Output.new(columns, rows)

    output =
      RenderNodeToOutput.render_node_to_output(root_node, output,
        offset_x: 0,
        offset_y: 0,
        transformers: [],
        skip_static_elements: false
      )

    {rendered_output, _height} = Output.get(output)

    static_output = capture_static_output(root_node, columns, rows)
    normalize_output(static_output, rendered_output)
  end

  defp extract_element({%DOMElement{} = element, _bg_color}), do: element
  defp extract_element(%DOMElement{} = element), do: element
  defp extract_element(%TextNode{} = node), do: node
  defp extract_element(nil), do: nil
  defp extract_element(element), do: element

  defp build_dom_tree(%DOMElement{} = parent, %DOMElement{} = element) do
    Dom.append_child_node(parent, element)
  end

  defp build_dom_tree(%DOMElement{} = parent, %TextNode{} = element) do
    Dom.append_child_node(parent, element)
  end

  defp build_dom_tree(%DOMElement{} = parent, element) when is_map(element) do
    node_name = Map.get(element, :node_name)
    style = Map.get(element, :style, %{})
    children = Map.get(element, :children, [])
    text = Map.get(element, :text)
    transform = Map.get(element, :internal_transform)

    child_node =
      case node_name do
        :ink_text ->
          text_node = Dom.create_node(:ink_text)
          text_node = %{text_node | style: merge_styles(text_node.style, style)}

          text_node =
            if transform do
              %{text_node | internal_transform: transform}
            else
              text_node
            end

          if text do
            text_child = Dom.create_text_node(to_string(text))
            %{text_node | child_nodes: [text_child]}
          else
            text_node
          end

        :ink_box ->
          box_node = Dom.create_node(:ink_box)
          %{box_node | style: merge_styles(box_node.style, style)}

        :ink_root ->
          Dom.create_node(:ink_root)

        _ ->
          nil
      end

    case child_node do
      nil ->
        parent

      node ->
        node =
          Enum.reduce(children, node, fn child, acc ->
            build_dom_tree(acc, extract_element(child))
          end)

        Dom.append_child_node(parent, node)
    end
  end

  defp build_dom_tree(%DOMElement{} = parent, element) when is_binary(element) do
    text_node = Dom.create_text_node(element)
    Dom.append_child_node(parent, text_node)
  end

  defp build_dom_tree(%DOMElement{} = parent, elements) when is_list(elements) do
    Enum.reduce(elements, parent, fn element, acc ->
      build_dom_tree(acc, extract_element(element))
    end)
  end

  defp build_dom_tree(%DOMElement{} = parent, _element), do: parent

  defp merge_styles(%Eink.Styles{} = existing, %Eink.Styles{} = new) do
    Eink.Styles.merge(existing, new)
  end

  defp merge_styles(%Eink.Styles{} = existing, new_attrs) when is_map(new_attrs) do
    Eink.Styles.merge(existing, new_attrs)
  end

  defp merge_styles(existing, _new), do: existing

  defp emit_layout_listeners(%DOMElement{internal_layout_listeners: nil} = root), do: root

  defp emit_layout_listeners(%DOMElement{internal_layout_listeners: listeners} = root) do
    if listeners && MapSet.size(listeners) > 0 do
      Enum.each(listeners, fn listener -> listener.() end)
    end

    root
  end

  defp emit_layout_listeners(_), do: :ok

  defp capture_static_output(%DOMElement{static_node: nil}, _columns, _rows), do: ""

  defp capture_static_output(%DOMElement{static_node: static_node}, columns, rows)
       when not is_nil(static_node) do
    output = Output.new(columns, rows)

    output =
      RenderNodeToOutput.render_node_to_output(static_node, output,
        offset_x: 0,
        offset_y: 0,
        transformers: [],
        skip_static_elements: false
      )

    {static_output, _height} = Output.get(output)
    static_output
  end

  defp capture_static_output(_, _, _), do: ""

  defp normalize_output("", dynamic_output), do: dynamic_output
  defp normalize_output(static_output, ""), do: static_output

  defp normalize_output(static_output, dynamic_output) do
    normalized_static =
      if String.ends_with?(static_output, "\n") do
        String.slice(static_output, 0..-2//1)
      else
        static_output
      end

    normalized_static <> "\n" <> dynamic_output
  end
end
