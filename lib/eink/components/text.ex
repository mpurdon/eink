defmodule Eink.Components.Text do
  @moduledoc """
  Text component for displaying styled text.

  Supports various text styling options via the chalk-like interface.

  ## Props

  - `:color` - Foreground color (named, hex, rgb, ansi256)
  - `:background_color` - Background color
  - `:dim_color` - Dim the color (boolean)
  - `:bold` - Bold text (boolean)
  - `:italic` - Italic text (boolean)
  - `:underline` - Underlined text (boolean)
  - `:strikethrough` - Strikethrough text (boolean)
  - `:inverse` - Inverse colors (boolean)
  - `:wrap` - Text wrap mode (:wrap | :truncate | :truncate_end | :truncate_start | :truncate_middle | :end | :middle)

  ### Accessibility Props

  - `:aria_label` - Label for screen readers
  - `:aria_hidden` - Hide from screen readers (boolean)

  ## Example

      text([color: "green", bold: true],
        text([color: "red"], "Hello "),
        "World"
      )
  """

  alias Eink.Dom.Dom
  alias Eink.Dom.Node.DOMElement
  alias Eink.Dom.Node.TextNode
  alias Eink.Styles
  alias Eink.Styles.Colorize

  @type text_wrap ::
          :wrap
          | :truncate
          | :truncate_end
          | :truncate_start
          | :truncate_middle
          | :end
          | :middle

  @type text_opt ::
          {:color, String.t()}
          | {:background_color, String.t()}
          | {:dim_color, boolean()}
          | {:bold, boolean()}
          | {:italic, boolean()}
          | {:underline, boolean()}
          | {:strikethrough, boolean()}
          | {:inverse, boolean()}
          | {:wrap, text_wrap()}
          | {:aria_label, String.t()}
          | {:aria_hidden, boolean()}

  @type text_opts :: [text_opt()]

  @doc """
  Creates a Text component.

  Children can be strings, numbers, or nested components.
  If children is nil or empty, returns nil.
  """
  @spec text(text_opts(), [term()] | (-> [term()]) | nil) :: DOMElement.t() | nil

  def text(opts \\ [])

  def text(opts) when is_list(opts) do
    text(opts, [])
  end

  def text(opts, child1)
      when is_list(opts) and not is_list(child1) and not is_function(child1, 0) do
    text(opts, [child1])
  end

  def text(opts, child1, child2) when is_list(opts) and not is_list(child1) do
    text(opts, [child1, child2])
  end

  def text(opts, child1, child2, child3) when is_list(opts) and not is_list(child1) do
    text(opts, [child1, child2, child3])
  end

  def text(opts, child1, child2, child3, child4) when is_list(opts) and not is_list(child1) do
    text(opts, [child1, child2, child3, child4])
  end

  def text(_opts, nil), do: nil
  def text(_opts, []), do: nil

  def text(opts, children) when is_function(children, 0) do
    text(opts, children.())
  end

  def text(opts, children) when is_list(opts) and not is_list(children) do
    text(opts, [children])
  end

  def text(opts, children) when is_list(opts) do
    color = Keyword.get(opts, :color)
    background_color = Keyword.get(opts, :background_color)
    dim_color = Keyword.get(opts, :dim_color, false)
    bold = Keyword.get(opts, :bold, false)
    italic = Keyword.get(opts, :italic, false)
    underline = Keyword.get(opts, :underline, false)
    strikethrough = Keyword.get(opts, :strikethrough, false)
    inverse = Keyword.get(opts, :inverse, false)
    wrap = Keyword.get(opts, :wrap, :wrap)

    aria_label = Keyword.get(opts, :aria_label)
    aria_hidden = Keyword.get(opts, :aria_hidden, false)

    normalized_children = normalize_children(children)

    if normalized_children == [] do
      nil
    else
      has_styles =
        color || background_color || dim_color || bold || italic || underline ||
          strikethrough || inverse

      transform_fn =
        if has_styles do
          build_transform_fn(
            color,
            background_color,
            dim_color,
            bold,
            italic,
            underline,
            strikethrough,
            inverse
          )
        else
          nil
        end

      element =
        Dom.create_node(:ink_text)
        |> Dom.set_style(%Styles{
          flexGrow: 0,
          flexShrink: 1,
          flexDirection: :row,
          textWrap: wrap
        })
        |> put_transform(transform_fn)
        |> put_aria_props(aria_label, aria_hidden)
        |> append_children(normalized_children)

      element
    end
  end

  defp build_transform_fn(
         color,
         bg_color,
         dim_color,
         bold,
         italic,
         underline,
         strikethrough,
         inverse
       ) do
    fn text, _index ->
      text
      |> apply_style(dim_color, &Colorize.dim/1)
      |> apply_color(color, :foreground)
      |> apply_color(bg_color, :background)
      |> apply_style(bold, &Colorize.bold/1)
      |> apply_style(italic, &Colorize.italic/1)
      |> apply_style(underline, &Colorize.underline/1)
      |> apply_style(strikethrough, &Colorize.strikethrough/1)
      |> apply_style(inverse, &Colorize.inverse/1)
    end
  end

  defp apply_style(text, true, style_fn), do: style_fn.(text)
  defp apply_style(text, false, _style_fn), do: text
  defp apply_style(text, nil, _style_fn), do: text

  defp apply_color(text, nil, _type), do: text
  defp apply_color(text, color, :foreground), do: Colorize.colorize(text, color, :foreground)
  defp apply_color(text, color, :background), do: Colorize.colorize(text, color, :background)

  defp put_transform(%DOMElement{} = element, transform_fn) when is_function(transform_fn, 2) do
    %{element | internal_transform: transform_fn}
  end

  defp put_transform(element, _), do: element

  defp put_aria_props(element, aria_label, aria_hidden) do
    element
    |> maybe_put_attribute("aria-label", aria_label)
    |> maybe_put_attribute("aria-hidden", if(aria_hidden, do: true, else: nil))
  end

  defp maybe_put_attribute(element, _key, nil), do: element
  defp maybe_put_attribute(element, key, value), do: Dom.set_attribute(element, key, value)

  defp append_children(element, []), do: element

  defp append_children(element, children) do
    Enum.reduce(children, element, fn child, acc ->
      Dom.append_child_node(acc, child)
    end)
  end

  defp normalize_children(children) when is_list(children) do
    children
    |> Enum.flat_map(&normalize_child/1)
    |> Enum.filter(fn
      %TextNode{node_value: ""} -> false
      _ -> true
    end)
  end

  defp normalize_children(child), do: normalize_child(child)

  defp normalize_child(nil), do: []

  defp normalize_child(%DOMElement{} = el), do: [el]

  defp normalize_child(%TextNode{} = node), do: [node]

  defp normalize_child(%{__struct__: _} = component), do: [component]

  defp normalize_child(child) when is_binary(child) do
    if child == "", do: [], else: [Dom.create_text_node(child)]
  end

  defp normalize_child(child) when is_number(child) do
    [Dom.create_text_node(to_string(child))]
  end

  defp normalize_child(children) when is_list(children) do
    Enum.flat_map(children, &normalize_child/1)
  end

  defp normalize_child(_), do: []

  @doc """
  Creates a text node with inherited background color context.

  This is used when rendering text inside a Box that has a background color.
  """
  @spec text_with_bg_context(text_opts(), String.t() | nil, [term()]) :: DOMElement.t() | nil
  def text_with_bg_context(opts, inherited_bg, children) do
    effective_bg = Keyword.get(opts, :background_color) || inherited_bg
    text(opts, children)
  end
end
