defmodule Eink.Components.Newline do
  @moduledoc """
  Newline component for adding line breaks.

  Adds one or more newline (`\n`) characters. Must be used within Text components.

  ## Props

  - `:count` - Number of newlines to insert (default: 1)

  ## Example

      text([],
        "Hello",
        newline([]),
        "World"
      )
  """

  alias Eink.Dom.Dom

  @type newline_opt :: {:count, non_neg_integer()}

  @doc """
  Creates a Newline component.

  By default inserts one newline character.
  """
  @spec newline([newline_opt()]) :: Eink.Dom.Node.TextNode.t()
  def newline(opts \\ []) do
    count = Keyword.get(opts, :count, 1)
    text = String.duplicate("\n", max(1, count))
    Dom.create_text_node(text)
  end
end
