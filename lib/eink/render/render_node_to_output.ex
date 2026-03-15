defmodule Eink.Render.RenderNodeToOutput do
  @moduledoc """
  Renders a DOMElement tree to an Output canvas.

  Recursively walks the DOM tree and:
  - For ink-text nodes: squash text, apply transforms, write to output
  - For ink-box nodes: render background, border, children
  - For ink-root nodes: render children

  Handles:
  - Overflow clipping
  - Text wrapping and truncation
  - Background colors and borders
  - Output transformers

  Based on Ink's render-node-to-output.ts
  """

  alias Eink.Dom.Node.{DOMElement, TextNode}
  alias Eink.Dom.SquashTextNodes
  alias Eink.Render.{WrapText, RenderBorder, RenderBackground}
  alias Eink.Output
  alias Eink.Output.MeasureText

  @type output_transformer :: (String.t(), non_neg_integer() -> String.t())

  @doc """
  Renders a DOM element tree to the output canvas.

  Options:
  - `:offsetX` - X offset for absolute positioning
  - `:offsetY` - Y offset for absolute positioning
  - `:transformers` - list of output transformer functions
  - `:skip_static_elements` - whether to skip static elements
  """
  @spec render_node_to_output(DOMElement.t(), Output.t(), keyword()) :: Output.t()
  def render_node_to_output(%DOMElement{yoga_node: nil}, output, _opts) do
    output
  end

  def render_node_to_output(%DOMElement{internal_static: true} = node, output, opts) do
    if Keyword.get(opts, :skip_static_elements, false) do
      output
    else
      do_render_node(node, output, opts)
    end
  end

  def render_node_to_output(%DOMElement{} = node, output, opts) do
    if display_none?(node.yoga_node) do
      output
    else
      do_render_node(node, output, opts)
    end
  end

  def render_node_to_output(%TextNode{}, output, _opts) do
    output
  end

  defp do_render_node(%DOMElement{} = node, output, opts) do
    offset_x = Keyword.get(opts, :offset_x, 0)
    offset_y = Keyword.get(opts, :offset_y, 0)
    transformers = Keyword.get(opts, :transformers, [])
    skip_static = Keyword.get(opts, :skip_static_elements, false)

    if skip_static and node.internal_static do
      output
    else
      yoga_node = node.yoga_node

      if yoga_node == nil or display_none?(yoga_node) do
        output
      else
        x = offset_x + get_computed_left(yoga_node)
        y = offset_y + get_computed_top(yoga_node)

        new_transformers =
          if is_function(node.internal_transform, 2) do
            [node.internal_transform | transformers]
          else
            transformers
          end

        case node.node_name do
          :ink_text ->
            render_text_node(node, output, x, y, new_transformers)

          :ink_box ->
            render_box_node(node, output, x, y, new_transformers, skip_static)

          :ink_root ->
            render_container_node(node, output, x, y, new_transformers, skip_static)

          _ ->
            output
        end
      end
    end
  end

  defp render_text_node(%DOMElement{} = node, output, x, y, transformers) do
    text = SquashTextNodes.squash_text_nodes(node)

    if text != "" do
      yoga_node = node.yoga_node
      current_width = MeasureText.widest_line(text)
      max_width = get_max_width(yoga_node)

      text =
        if current_width > max_width do
          text_wrap = node.style.textWrap || :wrap
          WrapText.wrap_text(text, max_width, text_wrap)
        else
          text
        end

      text = apply_padding_to_text(node, text)

      Output.write(output, x, y, text, transformers: transformers)
    else
      output
    end
  end

  defp render_box_node(%DOMElement{} = node, output, x, y, transformers, skip_static) do
    output = RenderBackground.render_background(x, y, node, output)
    output = RenderBorder.render_border(x, y, node, output)

    clipped = maybe_clip(node, output, x, y)

    output =
      Enum.reduce(node.child_nodes, output, fn child, acc_output ->
        render_node_to_output(child, acc_output,
          offset_x: x,
          offset_y: y,
          transformers: transformers,
          skip_static_elements: skip_static
        )
      end)

    if clipped do
      Output.unclip(output)
    else
      output
    end
  end

  defp render_container_node(%DOMElement{} = node, output, x, y, transformers, skip_static) do
    Enum.reduce(node.child_nodes, output, fn child, acc_output ->
      render_node_to_output(child, acc_output,
        offset_x: x,
        offset_y: y,
        transformers: transformers,
        skip_static_elements: skip_static
      )
    end)
  end

  defp maybe_clip(%DOMElement{style: style, yoga_node: yoga_node}, output, x, y) do
    clip_horizontally = style.overflowX == :hidden or style.overflow == :hidden
    clip_vertically = style.overflowY == :hidden or style.overflow == :hidden

    if clip_horizontally or clip_vertically do
      x1 =
        if clip_horizontally do
          x + get_computed_border(yoga_node, :left)
        else
          nil
        end

      x2 =
        if clip_horizontally do
          x + get_computed_width(yoga_node) - get_computed_border(yoga_node, :right)
        else
          nil
        end

      y1 =
        if clip_vertically do
          y + get_computed_border(yoga_node, :top)
        else
          nil
        end

      y2 =
        if clip_vertically do
          y + get_computed_height(yoga_node) - get_computed_border(yoga_node, :bottom)
        else
          nil
        end

      Output.clip(output, %{x1: x1, x2: x2, y1: y1, y2: y2})
      true
    else
      false
    end
  end

  defp apply_padding_to_text(%DOMElement{child_nodes: [first_child | _]} = _node, text) do
    yoga_node = get_child_yoga_node(first_child)

    if yoga_node do
      offset_x = get_computed_left(yoga_node)
      offset_y = get_computed_top(yoga_node)

      text =
        if offset_y > 0 do
          String.duplicate("\n", offset_y) <> text
        else
          text
        end

      if offset_x > 0 do
        indent_string(text, offset_x)
      else
        text
      end
    else
      text
    end
  end

  defp apply_padding_to_text(%DOMElement{}, text), do: text

  defp indent_string(text, spaces) do
    indent = String.duplicate(" ", spaces)

    text
    |> String.split("\n")
    |> Enum.map(fn line -> indent <> line end)
    |> Enum.join("\n")
  end

  defp get_child_yoga_node(%DOMElement{yoga_node: yoga_node}), do: yoga_node
  defp get_child_yoga_node(%TextNode{}), do: nil

  defp display_none?(nil), do: false

  defp display_none?(yoga_node) do
    Eink.Layout.Flex.get_computed_layout(yoga_node)[:display] == :none
  rescue
    _ -> false
  end

  defp get_computed_left(nil), do: 0

  defp get_computed_left(yoga_node) do
    Eink.Layout.Flex.get_computed_layout(yoga_node)[:left] || 0
  end

  defp get_computed_top(nil), do: 0

  defp get_computed_top(yoga_node) do
    Eink.Layout.Flex.get_computed_layout(yoga_node)[:top] || 0
  end

  defp get_computed_width(nil), do: 80

  defp get_computed_width(yoga_node) do
    Eink.Layout.Flex.get_computed_layout(yoga_node)[:width] || 80
  end

  defp get_computed_height(nil), do: 24

  defp get_computed_height(yoga_node) do
    Eink.Layout.Flex.get_computed_layout(yoga_node)[:height] || 24
  end

  defp get_computed_border(yoga_node, :left) do
    layout = Eink.Layout.Flex.get_computed_layout(yoga_node)
    layout[:border_left] || 0
  end

  defp get_computed_border(yoga_node, :right) do
    layout = Eink.Layout.Flex.get_computed_layout(yoga_node)
    layout[:border_right] || 0
  end

  defp get_computed_border(yoga_node, :top) do
    layout = Eink.Layout.Flex.get_computed_layout(yoga_node)
    layout[:border_top] || 0
  end

  defp get_computed_border(yoga_node, :bottom) do
    layout = Eink.Layout.Flex.get_computed_layout(yoga_node)
    layout[:border_bottom] || 0
  end

  defp get_max_width(nil) do
    80
  end

  defp get_max_width(yoga_node) do
    layout = Eink.Layout.Flex.get_computed_layout(yoga_node)
    width = layout[:width] || 80
    padding_left = layout[:padding_left] || 0
    padding_right = layout[:padding_right] || 0
    border_left = layout[:border_left] || 0
    border_right = layout[:border_right] || 0

    width - padding_left - padding_right - border_left - border_right
  end

  @doc """
  Renders a DOM element tree to a screen reader compatible string.

  This is a simplified text-only output for accessibility.
  """
  @spec render_node_to_screen_reader_output(DOMElement.t(), keyword()) :: String.t()
  def render_node_to_screen_reader_output(%DOMElement{} = node, opts \\ []) do
    parent_role = Keyword.get(opts, :parent_role)
    skip_static = Keyword.get(opts, :skip_static_elements, false)

    if skip_static and node.internal_static do
      ""
    else
      if display_none?(node.yoga_node) do
        ""
      else
        case node.node_name do
          :ink_text ->
            SquashTextNodes.squash_text_nodes(node)

          :ink_box ->
            render_children_screen_reader(node, parent_role, skip_static)

          :ink_root ->
            render_children_screen_reader(node, nil, skip_static)

          _ ->
            ""
        end
        |> add_accessibility(node, parent_role)
      end
    end
  end

  defp render_children_screen_reader(
         %DOMElement{style: style, child_nodes: children},
         parent_role,
         skip_static
       ) do
    separator =
      case style.flexDirection do
        dir when dir in [:row, :row_reverse] -> " "
        _ -> "\n"
      end

    ordered_children =
      case style.flexDirection do
        :row_reverse -> Enum.reverse(children)
        :column_reverse -> Enum.reverse(children)
        _ -> children
      end

    ordered_children
    |> Enum.map(fn child ->
      render_node_to_screen_reader_output(child,
        parent_role: parent_role,
        skip_static_elements: skip_static
      )
    end)
    |> Enum.filter(&(&1 != ""))
    |> Enum.join(separator)
  end

  defp add_accessibility(output, %DOMElement{internal_accessibility: nil}, _parent_role),
    do: output

  defp add_accessibility(output, %DOMElement{internal_accessibility: accessibility}, parent_role) do
    role = accessibility[:role]
    state = accessibility[:state]

    output =
      if state and map_size(state) > 0 do
        state_desc =
          state
          |> Enum.filter(fn {_k, v} -> v end)
          |> Enum.map(fn {k, _v} -> Atom.to_string(k) end)
          |> Enum.join(", ")

        if state_desc != "" do
          "(#{state_desc}) #{output}"
        else
          output
        end
      else
        output
      end

    if role and role != parent_role do
      "#{role}: #{output}"
    else
      output
    end
  end
end
