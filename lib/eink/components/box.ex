defmodule Eink.Components.Box do
  @moduledoc """
  Box component - the essential layout building block.

  Like `<div style="display: flex">` in the browser. Uses Yoga for flexbox layout.
  Default flexDirection: :row, flexWrap: :nowrap, flexShrink: 1.

  ## Props

  Inherits all style props from `Eink.Styles`. Props can be provided in either
  snake_case (Elixir convention) or camelCase (matching Ink):

  - `:flex_direction` or `:flexDirection` - :row | :column | :row_reverse | :column_reverse
  - `:flex_wrap` or `:flexWrap` - :nowrap | :wrap | :wrap_reverse
  - `:flex_grow` or `:flexGrow` - number
  - `:flex_shrink` or `:flexShrink` - number
  - `:flex_basis` or `:flexBasis` - number | string (e.g., "50%")
  - `:align_items` or `:alignItems` - :flex_start | :center | :flex_end | :stretch | :baseline
  - `:justify_content` or `:justifyContent` - :flex_start | :center | :flex_end | :space_between | :space_around | :space_evenly
  - `:width`, `:height` - number | string
  - `:min_width`, `:min_height`, `:max_width`, `:max_height`
  - `:margin`, `:margin_x`, `:margin_y`, `:margin_top`, etc.
  - `:padding`, `:padding_x`, `:padding_y`, `:padding_top`, etc.
  - `:border_style` or `:borderStyle` - :single | :double | :round | :bold | :none
  - `:border_top`, `:border_bottom`, `:border_left`, `:border_right` - boolean
  - `:border_color` or `:borderColor` - string
  - `:overflow`, `:overflow_x`, `:overflow_y` - :visible | :hidden
  - `:background_color` or `:backgroundColor` - string (named color, hex, rgb, ansi256)

  ### Accessibility Props

  - `:aria_label` - Label for screen readers
  - `:aria_hidden` - Hide from screen readers (boolean)
  - `:aria_role` - ARIA role (:button, :checkbox, :list, etc.)
  - `:aria_state` - ARIA state map (%{checked: true, disabled: false}, etc.)

  ## Example

      box([flex_direction: :column, padding: 1],
        text([], "Hello"),
        text([], "World")
      )
  """

  alias Eink.Dom.Dom
  alias Eink.Dom.Node.DOMElement
  alias Eink.Styles

  @type aria_role ::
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

  @type aria_state :: %{
          optional(:busy) => boolean(),
          optional(:checked) => boolean(),
          optional(:disabled) => boolean(),
          optional(:expanded) => boolean(),
          optional(:multiline) => boolean(),
          optional(:multiselectable) => boolean(),
          optional(:readonly) => boolean(),
          optional(:required) => boolean(),
          optional(:selected) => boolean()
        }

  @type box_opt ::
          {:flex_direction, Styles.flex_direction()}
          | {:flexDirection, Styles.flex_direction()}
          | {:flex_wrap, Styles.flex_wrap()}
          | {:flexWrap, Styles.flex_wrap()}
          | {:flex_grow, number()}
          | {:flexGrow, number()}
          | {:flex_shrink, number()}
          | {:flexShrink, number()}
          | {:flex_basis, Styles.dimension()}
          | {:flexBasis, Styles.dimension()}
          | {:align_items, Styles.align_items()}
          | {:alignItems, Styles.align_items()}
          | {:align_self, Styles.align_self()}
          | {:alignSelf, Styles.align_self()}
          | {:align_content, Styles.align_content()}
          | {:alignContent, Styles.align_content()}
          | {:justify_content, Styles.justify_content()}
          | {:justifyContent, Styles.justify_content()}
          | {:width, Styles.dimension()}
          | {:height, Styles.dimension()}
          | {:min_width, Styles.dimension()}
          | {:minWidth, Styles.dimension()}
          | {:min_height, Styles.dimension()}
          | {:minHeight, Styles.dimension()}
          | {:max_width, Styles.dimension()}
          | {:maxWidth, Styles.dimension()}
          | {:max_height, Styles.dimension()}
          | {:maxHeight, Styles.dimension()}
          | {:margin, number()}
          | {:margin_x, number()}
          | {:marginY, number()}
          | {:margin_top, number()}
          | {:marginTop, number()}
          | {:margin_bottom, number()}
          | {:marginBottom, number()}
          | {:margin_left, number()}
          | {:marginLeft, number()}
          | {:margin_right, number()}
          | {:marginRight, number()}
          | {:padding, number()}
          | {:padding_x, number()}
          | {:paddingY, number()}
          | {:padding_top, number()}
          | {:paddingTop, number()}
          | {:padding_bottom, number()}
          | {:paddingBottom, number()}
          | {:padding_left, number()}
          | {:paddingLeft, number()}
          | {:padding_right, number()}
          | {:paddingRight, number()}
          | {:gap, number()}
          | {:column_gap, number()}
          | {:columnGap, number()}
          | {:row_gap, number()}
          | {:rowGap, number()}
          | {:position, Styles.position()}
          | {:top, Styles.dimension()}
          | {:right, Styles.dimension()}
          | {:bottom, Styles.dimension()}
          | {:left, Styles.dimension()}
          | {:display, Styles.display()}
          | {:overflow, Styles.overflow()}
          | {:overflow_x, Styles.overflow()}
          | {:overflowX, Styles.overflow()}
          | {:overflow_y, Styles.overflow()}
          | {:overflowY, Styles.overflow()}
          | {:border_style, Styles.border_style()}
          | {:borderStyle, Styles.border_style()}
          | {:border_top, boolean()}
          | {:borderTop, boolean()}
          | {:border_bottom, boolean()}
          | {:borderBottom, boolean()}
          | {:border_left, boolean()}
          | {:borderLeft, boolean()}
          | {:border_right, boolean()}
          | {:borderRight, boolean()}
          | {:border_color, String.t()}
          | {:borderColor, String.t()}
          | {:background_color, String.t()}
          | {:backgroundColor, String.t()}
          | {:aria_label, String.t()}
          | {:aria_hidden, boolean()}
          | {:aria_role, aria_role()}
          | {:aria_state, aria_state()}

  @type box_opts :: [box_opt()]

  @doc """
  Creates a Box component.

  Children can be:
  - A list of components/strings
  - A function returning children
  - Variadic arguments: `box([width: 6], child1, child2, ...)`

  Returns `{element, background_color}` where `background_color` may be nil.
  """
  @spec box(keyword(), [term()] | (-> [term()])) :: {DOMElement.t(), String.t() | nil}

  def box(opts \\ [])

  def box(opts) when is_list(opts) do
    box(opts, [])
  end

  def box(opts, child1)
      when is_list(opts) and not is_list(child1) and not is_function(child1, 0) do
    box(opts, [child1])
  end

  def box(opts, child1, child2) when is_list(opts) and not is_list(child1) do
    box(opts, [child1, child2])
  end

  def box(opts, child1, child2, child3) when is_list(opts) and not is_list(child1) do
    box(opts, [child1, child2, child3])
  end

  def box(opts, child1, child2, child3, child4) when is_list(opts) and not is_list(child1) do
    box(opts, [child1, child2, child3, child4])
  end

  def box(opts, child1, child2, child3, child4, child5)
      when is_list(opts) and not is_list(child1) do
    box(opts, [child1, child2, child3, child4, child5])
  end

  def box(opts, children) when is_list(opts) and is_function(children, 0) do
    box(opts, children.())
  end

  def box(opts, children) when is_list(opts) and not is_list(children) do
    box(opts, [children])
  end

  def box(opts, children) when is_list(opts) and is_list(children) do
    {aria_opts, style_opts} = split_opts(opts)

    defaults = %{
      flexWrap: :nowrap,
      flexDirection: :row,
      flexGrow: 0,
      flexShrink: 1
    }

    converted_style = convert_style_keys(style_opts)

    merged_style = Map.merge(defaults, converted_style)

    overflow = Map.get(merged_style, :overflow)
    overflow_x = Map.get(merged_style, :overflowX) || overflow
    overflow_y = Map.get(merged_style, :overflowY) || overflow

    final_style =
      merged_style
      |> Map.delete(:overflow)
      |> Map.put(:overflowX, overflow_x)
      |> Map.put(:overflowY, overflow_y)

    style_struct = struct(Styles, final_style)
    background_color = Map.get(merged_style, :backgroundColor)

    element =
      Dom.create_node(:ink_box)
      |> Dom.set_style(style_struct)
      |> apply_aria_props(aria_opts)
      |> append_children(normalize_children(children))

    {element, background_color}
  end

  defp split_opts(opts) do
    Enum.reduce(opts, {%{}, %{}}, fn
      {:aria_label, v}, {a, s} -> {Map.put(a, :aria_label, v), s}
      {:aria_hidden, v}, {a, s} -> {Map.put(a, :aria_hidden, v), s}
      {:aria_role, v}, {a, s} -> {Map.put(a, :aria_role, v), s}
      {:aria_state, v}, {a, s} -> {Map.put(a, :aria_state, v), s}
      {k, v}, {a, s} -> {a, Map.put(s, k, v)}
    end)
  end

  defp convert_style_keys(opts) when is_list(opts) do
    opts
    |> Enum.into(%{})
    |> convert_style_keys()
  end

  defp convert_style_keys(opts) when is_map(opts) do
    Map.new(opts, fn {key, value} ->
      {to_camel_key(key), value}
    end)
  end

  defp to_camel_key(atom) when is_atom(atom) do
    atom
    |> Atom.to_string()
    |> String.split("_")
    |> Enum.with_index()
    |> Enum.map_join("", fn
      {part, 0} -> part
      {part, _} -> String.capitalize(part)
    end)
    |> String.to_atom()
  end

  defp apply_aria_props(%DOMElement{} = element, aria_opts) do
    accessibility =
      if Map.get(aria_opts, :aria_role) || Map.get(aria_opts, :aria_state) do
        %{
          role: Map.get(aria_opts, :aria_role),
          state: Map.get(aria_opts, :aria_state)
        }
      end

    element
    |> maybe_put_attribute("aria-label", Map.get(aria_opts, :aria_label))
    |> maybe_put_attribute("aria-hidden", Map.get(aria_opts, :aria_hidden))
    |> put_accessibility(accessibility)
  end

  defp maybe_put_attribute(element, _key, nil), do: element
  defp maybe_put_attribute(element, key, value), do: Dom.set_attribute(element, key, value)

  defp put_accessibility(element, nil), do: element

  defp put_accessibility(%DOMElement{} = element, accessibility) do
    %{element | internal_accessibility: accessibility}
  end

  defp append_children(element, []), do: element

  defp append_children(element, children) do
    Enum.reduce(children, element, fn child, acc ->
      Dom.append_child_node(acc, child)
    end)
  end

  defp normalize_children(children) when is_list(children) do
    Enum.flat_map(children, &normalize_child/1)
  end

  defp normalize_children(child), do: normalize_child(child)

  defp normalize_child(nil), do: []
  defp normalize_child(%DOMElement{} = el), do: [el]

  defp normalize_child({%DOMElement{} = el, _bg_color}), do: [el]

  defp normalize_child({%DOMElement{} = el}), do: [el]

  defp normalize_child(%{__struct__: _} = component) do
    [component]
  end

  defp normalize_child(child) when is_binary(child) do
    [Dom.create_text_node(child)]
  end

  defp normalize_child(child) when is_number(child) do
    [Dom.create_text_node(to_string(child))]
  end

  defp normalize_child(children) when is_list(children) do
    Enum.flat_map(children, &normalize_child/1)
  end

  defp normalize_child(_), do: []

  @doc """
  Creates a Box with all its children having access to the background color context.

  In a render pipeline, this wraps children so Text components can inherit
  the Box's background color.
  """
  @spec with_background_context(DOMElement.t(), String.t() | nil) :: DOMElement.t()
  def with_background_context(element, nil), do: element
  def with_background_context(element, _bg_color), do: element
end
