defmodule Eink.Render.RenderBackground do
  @moduledoc """
  Renders background color for Box elements.

  Fills the content area (inside borders) with a background color.

  Based on Ink's render-background.ts
  """

  alias Eink.Styles.Colorize
  alias Eink.Dom.Node.DOMElement
  alias Eink.Output

  @doc """
  Renders the background fill for a DOMElement to the output canvas.

  Fills the content area (inside borders) with the background color.
  Returns the updated output.
  """
  @spec render_background(number(), number(), DOMElement.t(), Output.t()) :: Output.t()
  def render_background(x, y, %DOMElement{style: style, yoga_node: yoga_node} = _node, output)
      when not is_nil(yoga_node) do
    if style.backgroundColor do
      do_render_background(x, y, style, yoga_node, output)
    else
      output
    end
  end

  def render_background(_x, _y, _node, output), do: output

  defp do_render_background(x, y, style, yoga_node, output) do
    width = get_computed_width(yoga_node)
    height = get_computed_height(yoga_node)

    left_border_width = border_width(style, :left)
    right_border_width = border_width(style, :right)
    top_border_height = border_height(style, :top)
    bottom_border_height = border_height(style, :bottom)

    content_width = width - left_border_width - right_border_width
    content_height = height - top_border_height - bottom_border_height

    if content_width > 0 and content_height > 0 do
      background_line =
        String.duplicate(" ", content_width)
        |> Colorize.colorize(style.backgroundColor, :background)

      Enum.reduce(0..(content_height - 1), output, fn row, acc_output ->
        Output.write(
          acc_output,
          x + left_border_width,
          y + top_border_height + row,
          background_line,
          transformers: []
        )
      end)
    else
      output
    end
  end

  defp border_width(%{borderStyle: nil}, _side), do: 0
  defp border_width(%{borderStyle: :none}, _side), do: 0

  defp border_width(%{borderLeft: false}, :left), do: 0
  defp border_width(%{borderRight: false}, :right), do: 0
  defp border_width(%{borderStyle: _}, _side), do: 1

  defp border_height(%{borderStyle: nil}, _side), do: 0
  defp border_height(%{borderStyle: :none}, _side), do: 0

  defp border_height(%{borderTop: false}, :top), do: 0
  defp border_height(%{borderBottom: false}, :bottom), do: 0
  defp border_height(%{borderStyle: _}, _side), do: 1

  defp get_computed_width(yoga_node) when is_map(yoga_node) do
    yoga_node[:width] || 80
  end

  defp get_computed_width(_), do: 80

  defp get_computed_height(yoga_node) when is_map(yoga_node) do
    yoga_node[:height] || 24
  end

  defp get_computed_height(_), do: 24
end
