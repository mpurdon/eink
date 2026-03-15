defmodule Eink.Components.Spacer do
  @moduledoc """
  Spacer component - a flexible space that expands along the major axis.

  Useful as a shortcut for filling available space between elements.
  Equivalent to `<Box flexGrow={1} />`.

  ## Example

      box([flex_direction: :row],
        text([], "Left"),
        spacer([]),
        text([], "Right")
      )
  """

  alias Eink.Dom.Dom
  alias Eink.Styles

  @type spacer_opt :: {:flex_grow, number()}

  @doc """
  Creates a Spacer component.

  By default uses flexGrow: 1. The flex_grow option can customize this.
  """
  @spec spacer([spacer_opt()]) :: Eink.Dom.Node.DOMElement.t()
  def spacer(opts \\ []) do
    flex_grow = Keyword.get(opts, :flex_grow, 1)

    Dom.create_node(:ink_box)
    |> Dom.set_style(%Styles{flexGrow: flex_grow})
  end
end
