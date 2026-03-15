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
    initial_layout = compute_initial_layout(element, available_width, available_height)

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

    final_layout = %{final_layout | left: parent_pos.left + x, top: parent_pos.top + y}

    %{element | yoga_node: final_layout, child_nodes: children}
  end

  defp do_calculate_layout(%TextNode{} = node, x, y, _w, _h, parent_pos) do
    layout = %{
      left: parent_pos.left + x,
      top: parent_pos.top + y,
      width: MeasureText.measure_width(node.node_value),
      height: count_lines(node.node_value)
    }

    %{node | yoga_node: layout}
  end

  defp compute_initial_layout(%DOMElement{} = element, available_width, available_height) do
    style = element.style
    width = resolve_dimension(style.width, available_width) || measure_content_width(element)
    height = resolve_dimension(style.height, available_height) || 0

    width = resolve_min_max(width, style.minWidth, style.maxWidth, available_width)
    height = resolve_min_max(height, style.minHeight, style.maxHeight, available_height)

    default_layout()
    |> Map.put(:width, width)
    |> Map.put(:height, height)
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

    children_list =
      if direction in [:row_reverse, :column_reverse] do
        Enum.reverse(children)
      else
        children
      end

    {layout_children_result, _pos} =
      Enum.map_reduce(children_list, {x, y}, fn child, {cx, cy} ->
        laid_out_child = do_calculate_layout(child, cx, cy, width, height, parent_pos)

        child_size =
          case child do
            %TextNode{node_value: text} ->
              {MeasureText.measure_width(text), count_lines(text)}

            %DOMElement{yoga_node: layout} when is_map(layout) ->
              {layout.width, layout.height}

            _ ->
              {0, 0}
          end

        {new_cx, new_cy} =
          case direction do
            d when d in [:row, :row_reverse] ->
              {cx + elem(child_size, 0) + column_gap, cy}

            d when d in [:column, :column_reverse] ->
              {cx, cy + elem(child_size, 1) + row_gap}

            _ ->
              {cx + elem(child_size, 0) + column_gap, cy}
          end

        {laid_out_child, {new_cx, new_cy}}
      end)

    {layout_children_result, {0, 0}}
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
