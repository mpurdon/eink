defmodule Eink.Components.Transform do
  @moduledoc """
  Transform component for applying string transformations to children.

  Gives access to the string representation of child components and allows
  transforming it before output. Useful for applying gradients, clickable links,
  or other text effects that need the full rendered output.

  ## Props

  - `:transform` - Function (children_string, index) -> transformed_string
  - `:accessibility_label` - Screen reader text (optional)

  ## Example

      transform([transform: fn text, _index -> String.upcase(text) end],
        text([], "hello world")
      )
  """

  alias Eink.Dom.Dom
  alias Eink.Dom.Node.DOMElement
  alias Eink.Styles

  @type transform_fn :: (String.t(), non_neg_integer() -> String.t())

  @type transform_opt ::
          {:transform, transform_fn()}
          | {:accessibility_label, String.t()}

  @doc """
  Creates a Transform component.

  Returns nil if children is nil or empty.
  """
  @spec transform([transform_opt()], [term()] | (-> [term()]) | nil) :: DOMElement.t() | nil
  def transform(opts \\ [], children \\ [])

  def transform(_opts, nil), do: nil
  def transform(_opts, []), do: nil

  def transform(opts, children) when is_function(children, 0) do
    transform(opts, children.())
  end

  def transform(opts, children) when is_list(opts) do
    transform_fn = Keyword.get(opts, :transform)
    accessibility_label = Keyword.get(opts, :accessibility_label)

    normalized_children = normalize_children(children)

    if normalized_children == [] do
      nil
    else
      element =
        Dom.create_node(:ink_text)
        |> Dom.set_style(%Styles{
          flexGrow: 0,
          flexShrink: 1,
          flexDirection: :row
        })
        |> put_transform(transform_fn)
        |> maybe_put_accessibility_label(accessibility_label)
        |> append_children(normalized_children)

      element
    end
  end

  defp put_transform(%DOMElement{} = element, transform_fn)
       when is_function(transform_fn, 2) do
    %{element | internal_transform: transform_fn}
  end

  defp put_transform(element, _), do: element

  defp maybe_put_accessibility_label(element, nil), do: element

  defp maybe_put_accessibility_label(element, label) do
    Dom.set_attribute(element, "aria-label", label)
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
end
