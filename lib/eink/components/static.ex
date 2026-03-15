defmodule Eink.Components.Static do
  @moduledoc """
  Static component for permanently rendered output.

  `<Static>` permanently renders its output above everything else. It's useful
  for displaying things like completed tasks or logs that don't change after
  they're rendered. Similar to Ink's Static component.

  Items are rendered only once and remain fixed above dynamic content.
  The component tracks which items have been rendered and only renders new items.

  ## Props

  - `:items` - List of items to render
  - `:style` - Optional styles for the container (same as Box)

  ## Example

      static([items: ["Task 1 done", "Task 2 done"]],
        fn item, _index -> text([], item) end
      )
  """

  alias Eink.Dom.Dom
  alias Eink.Dom.Node.DOMElement
  alias Eink.Styles

  @type static_opt ::
          {:items, [term()]}
          | {:style, Styles.t() | keyword()}

  @type render_fn :: (term(), non_neg_integer() -> DOMElement.t())

  @doc """
  Creates a Static component.

  The second argument is a function that receives (item, index) and returns
  a renderable element for each item.
  """
  @spec static([static_opt()], render_fn()) :: DOMElement.t()
  def static(opts \\ [], render_fn)

  def static(opts, render_fn) when is_function(render_fn, 2) do
    items = Keyword.get(opts, :items, [])
    custom_style = Keyword.get(opts, :style, %{})

    style =
      case custom_style do
        %Styles{} = s -> s
        opts when is_list(opts) -> Styles.new(opts)
        _ -> %Styles{}
      end

    merged_style = %Styles{
      style
      | position: :absolute,
        flexDirection: :column
    }

    children =
      items
      |> Enum.with_index()
      |> Enum.map(fn {item, index} ->
        render_fn.(item, index)
      end)
      |> Enum.filter(&(&1 != nil))

    element =
      Dom.create_node(:ink_box)
      |> Dom.set_style(merged_style)
      |> put_static_marker(true)
      |> append_children(children)

    element
  end

  defp put_static_marker(%DOMElement{} = element, value) do
    %{element | internal_static: value}
  end

  defp append_children(element, []), do: element

  defp append_children(element, children) do
    Enum.reduce(children, element, fn child, acc ->
      Dom.append_child_node(acc, child)
    end)
  end

  @doc """
  Check if an element is a static element.
  """
  @spec static?(DOMElement.t()) :: boolean()
  def static?(%DOMElement{internal_static: true}), do: true
  def static?(_), do: false

  @doc """
  Create a static element from a list of pre-rendered children.
  This is useful when items have already been processed.
  """
  @spec from_children([DOMElement.t()], Styles.t() | keyword()) :: DOMElement.t()
  def from_children(children, style_opts \\ []) do
    style =
      case style_opts do
        %Styles{} = s -> s
        opts when is_list(opts) -> Styles.new(opts)
        _ -> %Styles{}
      end

    merged_style = %Styles{
      style
      | position: :absolute,
        flexDirection: :column
    }

    element =
      Dom.create_node(:ink_box)
      |> Dom.set_style(merged_style)
      |> put_static_marker(true)

    append_children(element, children)
  end
end
