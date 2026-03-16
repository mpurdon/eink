defmodule Eink.Layout.Flex do
  @moduledoc """
  Flexbox layout integration for Eink.

  Provides basic flexbox calculations for positioning DOM elements.
  This module implements a simplified flexbox layout algorithm since
  yoga-layout native bindings are not available in Elixir.

  The layout is stored in the yoga_node field as a map rather than
  a reference to a native node.
  """

  alias Eink.Dom.Node.{DOMElement, TextNode}
  alias Eink.Output.MeasureText
  alias Eink.Styles

  @type layout_result :: %{
          left: number(),
          top: number(),
          width: number(),
          height: number(),
          display: atom()
        }

  @type layout_node :: %{
          left: number(),
          top: number(),
          width: number(),
          height: number(),
          padding_top: number(),
          padding_right: number(),
          padding_bottom: number(),
          padding_left: number(),
          border_top: number(),
          border_right: number(),
          border_bottom: number(),
          border_left: number(),
          display: atom()
        }

  @doc """
  Calculates layout for a DOM element and its children.

  Returns the root element with computed layout stored in yoga_node.
  """
  @spec calculate_layout(DOMElement.t(), number(), number()) :: DOMElement.t()
  def calculate_layout(%DOMElement{} = root, width, height) do
    do_calculate_layout(root, 0, 0, width, height, %{left: 0, top: 0})
  end

  defp do_calculate_layout(
         %DOMElement{style: %{display: :none}} = element,
         _x,
         _y,
         _w,
         _h,
         _parent_pos
       ) do
    layout = default_layout()
    %{element | yoga_node: layout}
  end

  defp do_calculate_layout(
         %DOMElement{} = element,
         x,
         y,
         available_width,
         available_height,
         parent_pos
       ) do
    # Check if this is a flex item with computed size from parent
    computed_width = get_computed_width(element)
    computed_height = get_computed_height(element)

    initial_layout =
      compute_initial_layout(
        element,
        available_width,
        available_height,
        computed_width,
        computed_height
      )

    layout = compute_borders(element.style, initial_layout)
    layout = compute_padding(element.style, layout)

    content_width =
      layout.width - layout.border_left - layout.border_right - layout.padding_left -
        layout.padding_right

    content_height =
      layout.height - layout.border_top - layout.border_bottom - layout.padding_top -
        layout.padding_bottom

    {children, _} =
      layout_children(
        element.child_nodes,
        x + layout.border_left + layout.padding_left,
        y + layout.border_top + layout.padding_top,
        content_width,
        content_height,
        element.style,
        %{left: parent_pos.left + x, top: parent_pos.top + y}
      )

    final_layout =
      if layout.height == 0 or layout.width == 0 do
        {children_width, children_height} = measure_children(children)

        %{
          layout
          | width:
              max(
                layout.width,
                children_width + layout.border_left + layout.border_right + layout.padding_left +
                  layout.padding_right
              ),
            height:
              max(
                layout.height,
                children_height + layout.border_top + layout.border_bottom + layout.padding_top +
                  layout.padding_bottom
              )
        }
      else
        layout
      end

    final_layout = %{
      final_layout
      | left: trunc(parent_pos.left + x),
        top: trunc(parent_pos.top + y)
    }

    %{element | yoga_node: final_layout, child_nodes: children}
  end

  defp do_calculate_layout(%TextNode{} = node, x, y, _w, _h, parent_pos) do
    layout = %{
      left: trunc(parent_pos.left + x),
      top: trunc(parent_pos.top + y),
      width: MeasureText.measure_width(node.node_value),
      height: count_lines(node.node_value)
    }

    %{node | yoga_node: layout}
  end

  defp put_computed_dimensions(%DOMElement{yoga_node: yoga_node} = element, width, height) do
    layout =
      case yoga_node do
        %{} = map -> map
        _ -> %{}
      end

    layout = Map.put(layout, :computed_width, width)
    layout = if height, do: Map.put(layout, :computed_height, height), else: layout
    %{element | yoga_node: layout}
  end

  defp put_computed_dimensions(element, _, _), do: element

  defp compute_initial_layout(
         %DOMElement{} = element,
         available_width,
         available_height,
         computed_width,
         computed_height
       ) do
    style = element.style

    # Use computed width from flex layout if available
    width =
      cond do
        computed_width != nil -> computed_width
        true -> resolve_dimension(style.width, available_width) || measure_content_width(element)
      end

    height =
      cond do
        computed_height != nil -> computed_height
        true -> resolve_dimension(style.height, available_height) || 0
      end

    # DEBUG: IO.puts("compute_initial_layout: computed_width=#{inspect(computed_width)}, width=#{width}")

    width = resolve_min_max(width, style.minWidth, style.maxWidth, available_width)
    height = resolve_min_max(height, style.minHeight, style.maxHeight, available_height)

    default_layout()
    |> Map.put(:width, trunc(width))
    |> Map.put(:height, trunc(height))
    |> Map.put(:display, style.display || :flex)
  end

  defp default_layout do
    %{
      left: 0,
      top: 0,
      width: 0,
      height: 0,
      padding_top: 0,
      padding_right: 0,
      padding_bottom: 0,
      padding_left: 0,
      border_top: 0,
      border_right: 0,
      border_bottom: 0,
      border_left: 0,
      display: :flex
    }
  end

  defp compute_borders(style, layout) do
    if Styles.has_border?(style) do
      widths = Styles.get_border_widths(style)

      %{
        layout
        | border_top: widths.top,
          border_right: widths.right,
          border_bottom: widths.bottom,
          border_left: widths.left
      }
    else
      layout
    end
  end

  defp compute_padding(style, layout) do
    padding = Styles.get_padding(style)

    %{
      layout
      | padding_top: padding.top || 0,
        padding_right: padding.right || 0,
        padding_bottom: padding.bottom || 0,
        padding_left: padding.left || 0
    }
  end

  defp resolve_dimension(nil, _available), do: nil
  defp resolve_dimension(value, available) when is_number(value), do: value

  defp resolve_dimension(value, available) when is_binary(value) do
    case Styles.parse_dimension(value) do
      {:percent, pct} -> trunc(available * pct / 100)
      {:point, pts} -> pts
      nil -> nil
    end
  end

  defp resolve_min_max(value, min, max, available) do
    value =
      case resolve_dimension(min, available) do
        nil -> value
        min_val -> max(value, min_val)
      end

    case resolve_dimension(max, available) do
      nil -> value
      max_val -> min(value, max_val)
    end
  end

  defp measure_content_width(%DOMElement{child_nodes: children}) do
    Enum.reduce(children, 0, fn child, acc ->
      case child do
        %TextNode{node_value: text} ->
          max(acc, MeasureText.measure_width(text))

        %DOMElement{yoga_node: layout} when is_map(layout) ->
          max(acc, layout.width)

        _ ->
          acc
      end
    end)
  end

  defp count_lines(text) do
    text
    |> String.split("\n")
    |> length()
  end

  defp layout_children(children, x, y, width, height, style, parent_pos) do
    direction = style.flexDirection || :row
    gap = style.gap || 0
    column_gap = style.columnGap || gap
    row_gap = style.rowGap || gap
    justify_content = style.justifyContent || :flex_start
    align_items = style.alignItems || :stretch

    is_row = direction in [:row, :row_reverse]
    gap_size = if is_row, do: column_gap, else: row_gap

    children_list =
      if direction in [:row_reverse, :column_reverse] do
        Enum.reverse(children)
      else
        children
      end

    # First pass: calculate base sizes and measure children
    children_with_base =
      Enum.map(children_list, fn child ->
        base_info = calculate_base_size(child, width, height, is_row)
        {child, base_info}
      end)

    # Calculate flex_grow distribution
    total_flex_grow =
      Enum.reduce(children_with_base, 0, fn {_child, info}, acc ->
        acc + (info.flex_grow || 0)
      end)

    # Calculate total base size
    total_base_size =
      Enum.reduce(children_with_base, 0, fn {_child, info}, acc ->
        acc + info.base_size
      end)

    # Calculate available space for flex items
    main_axis_available = if is_row, do: width, else: height
    remaining_space = main_axis_available - total_base_size
    # Account for gaps between children
    gap_total = max(0, length(children_with_base) - 1) * gap_size
    remaining_space = remaining_space - gap_total

    # Second pass: calculate final sizes with flex_grow
    children_with_final =
      if total_flex_grow > 0 and remaining_space > 0 do
        Enum.map(children_with_base, fn {child, info} ->
          flex_size =
            if info.flex_grow > 0 do
              remaining_space * info.flex_grow / total_flex_grow
            else
              0
            end

          final_size = info.base_size + flex_size
          # DEBUG: IO.puts("Child final_size: #{final_size}, flex_size: #{flex_size}")
          {child, %{info | final_size: final_size}}
        end)
      else
        # No flex_grow or no remaining space - use base sizes
        Enum.map(children_with_base, fn {child, info} ->
          {child, %{info | final_size: info.base_size}}
        end)
      end

    # Third pass: position children
    {laid_out_children, _final_pos} =
      if is_row do
        position_row_children(
          children_with_final,
          x,
          y,
          width,
          height,
          gap_size,
          justify_content,
          align_items,
          parent_pos,
          direction
        )
      else
        position_column_children(
          children_with_final,
          x,
          y,
          width,
          height,
          gap_size,
          justify_content,
          align_items,
          parent_pos,
          direction
        )
      end

    {laid_out_children, {0, 0}}
  end

  defp calculate_base_size(child, width, height, is_row) do
    case child do
      %TextNode{node_value: text} ->
        text_width = MeasureText.measure_width(text)
        text_height = count_lines(text)

        %{
          base_size: if(is_row, do: text_width, else: text_height),
          cross_size: if(is_row, do: text_height, else: text_width),
          flex_grow: 0,
          flex_shrink: 1,
          flex_basis: nil,
          final_size: nil
        }

      %DOMElement{style: style} ->
        content_size = measure_content_size(child)
        flex_basis = resolve_dimension(style.flexBasis, if(is_row, do: width, else: height))
        flex_grow = style.flexGrow || 0
        flex_shrink = style.flexShrink || 1

        base_size =
          cond do
            flex_basis != nil and flex_basis > 0 -> flex_basis
            true -> if(is_row, do: content_size.width, else: content_size.height)
          end

        %{
          base_size: base_size,
          cross_size: if(is_row, do: content_size.height, else: content_size.width),
          flex_grow: flex_grow,
          flex_shrink: flex_shrink,
          flex_basis: flex_basis,
          final_size: nil
        }
    end
  end

  defp measure_content_size(%DOMElement{child_nodes: children}) do
    Enum.reduce(children, %{width: 0, height: 0}, fn child, acc ->
      case child do
        %TextNode{node_value: text} ->
          %{
            width: max(acc.width, MeasureText.measure_width(text)),
            height: acc.height + count_lines(text)
          }

        %DOMElement{yoga_node: layout} when is_map(layout) ->
          %{
            width: max(acc.width, layout.width),
            height: acc.height + layout.height
          }

        _ ->
          acc
      end
    end)
  end

  defp position_row_children(
         children_with_final,
         x,
         y,
         width,
         height,
         gap_size,
         justify_content,
         align_items,
         parent_pos,
         direction
       ) do
    total_main_size =
      Enum.reduce(children_with_final, 0, fn {_child, info}, acc ->
        acc + info.final_size
      end)

    gap_total = max(0, length(children_with_final) - 1) * gap_size
    total_size_with_gaps = total_main_size + gap_total

    # Calculate starting position based on justify_content
    start_x =
      case justify_content do
        :flex_end -> x + width - total_size_with_gaps
        :center -> x + (width - total_size_with_gaps) / 2
        # flex_start, space_between, space_around, space_evenly handled below
        _ -> x
      end

    # Handle space-between, space-around, space_evenly
    {start_x, extra_gap} =
      case justify_content do
        :space_between when length(children_with_final) > 1 ->
          extra = (width - total_main_size) / (length(children_with_final) - 1)
          {x, extra}

        :space_around when length(children_with_final) > 0 ->
          extra = (width - total_main_size) / (length(children_with_final) + 1)
          {x + extra, extra}

        :space_evenly when length(children_with_final) > 0 ->
          extra = (width - total_main_size) / (length(children_with_final) + 1)
          {x + extra, extra}

        _ ->
          {start_x, gap_size}
      end

    {laid_out, _} =
      Enum.map_reduce(children_with_final, {start_x, y}, fn {child, info}, {cx, cy} ->
        cross_size = get_cross_size(child, info.final_size, height, align_items, :row)

        # Store computed dimensions for flex items
        child_with_computed = put_computed_dimensions(child, info.final_size, nil)

        # DEBUG: IO.puts("position_row: final_size=#{info.final_size}, cx=#{cx}")

        laid_out =
          do_calculate_layout(
            child_with_computed,
            trunc(cx),
            trunc(cy + calculate_align_offset(cross_size, height, align_items, :row)),
            trunc(info.final_size),
            height,
            %{left: trunc(parent_pos.left + cx), top: trunc(parent_pos.top + cy)}
          )

        next_x = cx + info.final_size + extra_gap
        {laid_out, {next_x, cy}}
      end)

    {laid_out, {0, 0}}
  end

  defp position_column_children(
         children_with_final,
         x,
         y,
         width,
         height,
         gap_size,
         justify_content,
         align_items,
         parent_pos,
         direction
       ) do
    total_main_size =
      Enum.reduce(children_with_final, 0, fn {_child, info}, acc ->
        acc + info.final_size
      end)

    gap_total = max(0, length(children_with_final) - 1) * gap_size
    total_size_with_gaps = total_main_size + gap_total

    # Calculate starting position based on justify_content
    start_y =
      case justify_content do
        :flex_end -> y + height - total_size_with_gaps
        :center -> y + (height - total_size_with_gaps) / 2
        _ -> y
      end

    # Handle space-between, space-around, space_evenly
    {start_y, extra_gap} =
      case justify_content do
        :space_between when length(children_with_final) > 1 ->
          extra = (height - total_main_size) / (length(children_with_final) - 1)
          {y, extra}

        :space_around when length(children_with_final) > 0 ->
          extra = (height - total_main_size) / (length(children_with_final) + 1)
          {y + extra, extra}

        :space_evenly when length(children_with_final) > 0 ->
          extra = (height - total_main_size) / (length(children_with_final) + 1)
          {y + extra, extra}

        _ ->
          {start_y, gap_size}
      end

    {laid_out, _} =
      Enum.map_reduce(children_with_final, {x, start_y}, fn {child, info}, {cx, cy} ->
        cross_size = get_cross_size(child, info.final_size, width, align_items, :column)

        # Store computed dimensions for flex items
        child_with_computed = put_computed_dimensions(child, nil, info.final_size)

        laid_out =
          do_calculate_layout(
            child_with_computed,
            cx + calculate_align_offset(cross_size, width, align_items, :column),
            cy,
            width,
            trunc(info.final_size),
            %{left: parent_pos.left + cx, top: parent_pos.top + cy}
          )

        next_y = cy + info.final_size + extra_gap
        {laid_out, {cx, next_y}}
      end)

    {laid_out, {0, 0}}
  end

  defp get_cross_size(child, main_size, container_size, align_items, direction) do
    case child do
      %TextNode{node_value: text} ->
        if direction == :row do
          count_lines(text)
        else
          MeasureText.measure_width(text)
        end

      %DOMElement{style: %{alignSelf: alignSelf}} when alignSelf != nil and alignSelf != :auto ->
        # Use alignSelf for cross-axis size
        container_size

      %DOMElement{yoga_node: layout} when is_map(layout) ->
        if direction == :row do
          layout.height
        else
          layout.width
        end

      _ ->
        container_size
    end
  end

  defp calculate_align_offset(child_size, container_size, align_items, direction) do
    case align_items do
      :flex_end -> container_size - child_size
      :center -> (container_size - child_size) / 2
      # flex_start, stretch, baseline
      _ -> 0
    end
  end

  defp measure_children(children) do
    Enum.reduce(children, {0, 0}, fn child, {max_w, max_h} ->
      case child do
        %TextNode{node_value: text} ->
          {max(max_w, MeasureText.measure_width(text)), max_h + count_lines(text)}

        %DOMElement{yoga_node: layout} when is_map(layout) ->
          {max(max_w, layout.width), max_h + layout.height}

        _ ->
          {max_w, max_h}
      end
    end)
  end

  @doc """
  Gets the computed layout for a node.

  Returns nil if no layout is computed.
  """
  @spec get_computed_layout(reference() | map() | nil) :: layout_result() | nil
  def get_computed_layout(nil), do: nil

  def get_computed_layout(layout) when is_map(layout) do
    layout
  end

  def get_computed_layout(_), do: nil

  @doc """
  Applies styles from a Styles struct to a Yoga node.
  """
  @spec apply_styles(reference() | map() | nil, Styles.t()) :: :ok
  def apply_styles(nil, _styles), do: :ok
  def apply_styles(_layout, _styles), do: :ok

  @doc """
  Returns the computed width of a node.
  """
  @spec get_computed_width(reference() | map() | nil) :: number()
  def get_computed_width(nil), do: 0
  def get_computed_width(%{width: w}) when is_number(w), do: w
  def get_computed_width(_), do: 0

  @doc """
  Returns the computed height of a node.
  """
  @spec get_computed_height(reference() | map() | nil) :: number()
  def get_computed_height(nil), do: 0
  def get_computed_height(%{height: h}) when is_number(h), do: h
  def get_computed_height(_), do: 0

  @doc """
  Returns the computed left position of a node.
  """
  @spec get_computed_left(reference() | map() | nil) :: number()
  def get_computed_left(nil), do: 0
  def get_computed_left(%{left: l}) when is_number(l), do: l
  def get_computed_left(_), do: 0

  @doc """
  Returns the computed top position of a node.
  """
  @spec get_computed_top(reference() | map() | nil) :: number()
  def get_computed_top(nil), do: 0
  def get_computed_top(%{top: t}) when is_number(t), do: t
  def get_computed_top(_), do: 0
end
