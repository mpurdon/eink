defmodule Eink.Render.RenderBorder do
  @moduledoc """
  Renders borders around Box elements.

  Handles:
  - Single, double, round, bold, classic border styles
  - Custom border characters
  - Per-side border control
  - Border colors and dim colors

  Based on Ink's render-border.ts
  """

  alias Eink.Render.CliBoxes
  alias Eink.Styles.Colorize
  alias Eink.Dom.Node.DOMElement
  alias Eink.Output

  @doc """
  Renders the border for a DOMElement to the output canvas.

  Returns the updated output.
  """
  @spec render_border(number(), number(), DOMElement.t(), Output.t()) :: Output.t()
  def render_border(x, y, %DOMElement{style: style, yoga_node: yoga_node} = _node, output)
      when not is_nil(yoga_node) do
    if style.borderStyle do
      do_render_border(x, y, style, yoga_node, output)
    else
      output
    end
  end

  def render_border(_x, _y, _node, output), do: output

  defp do_render_border(x, y, style, yoga_node, output) do
    width = get_computed_width(yoga_node)
    height = get_computed_height(yoga_node)

    box = CliBoxes.get(style.borderStyle)

    top_border_color = style.borderTopColor || style.borderColor
    bottom_border_color = style.borderBottomColor || style.borderColor
    left_border_color = style.borderLeftColor || style.borderColor
    right_border_color = style.borderRightColor || style.borderColor

    show_top = style.borderTop != false
    show_bottom = style.borderBottom != false
    show_left = style.borderLeft != false
    show_right = style.borderRight != false

    content_width = width - if(show_left, do: 1, else: 0) - if(show_right, do: 1, else: 0)

    output =
      if show_top do
        top_border = build_top_border(box, show_left, show_right, content_width, top_border_color)
        top_border = maybe_dim(top_border, style.borderTopDimColor || style.borderDimColor)
        Output.write(output, x, y, top_border, transformers: [])
      else
        output
      end

    vertical_height =
      height - if(show_top, do: 1, else: 0) - if(show_bottom, do: 1, else: 0)

    output =
      if vertical_height > 0 do
        output =
          if show_left do
            left_border =
              build_vertical_border(box.left, vertical_height, left_border_color)
              |> maybe_dim(style.borderLeftDimColor || style.borderDimColor)

            Output.write(output, x, y + if(show_top, do: 1, else: 0), left_border,
              transformers: []
            )
          else
            output
          end

        if show_right do
          right_border =
            build_vertical_border(box.right, vertical_height, right_border_color)
            |> maybe_dim(style.borderRightDimColor || style.borderDimColor)

          Output.write(output, x + width - 1, y + if(show_top, do: 1, else: 0), right_border,
            transformers: []
          )
        else
          output
        end
      else
        output
      end

    output =
      if show_bottom do
        bottom_border =
          build_bottom_border(box, show_left, show_right, content_width, bottom_border_color)

        bottom_border =
          maybe_dim(bottom_border, style.borderBottomDimColor || style.borderDimColor)

        Output.write(output, x, y + height - 1, bottom_border, transformers: [])
      else
        output
      end

    output
  end

  defp build_top_border(box, show_left, show_right, content_width, color) do
    left_corner = if(show_left, do: box.topLeft, else: "")
    right_corner = if(show_right, do: box.topRight, else: "")
    line = String.duplicate(box.top, content_width)

    colorize(left_corner <> line <> right_corner, color)
  end

  defp build_bottom_border(box, show_left, show_right, content_width, color) do
    left_corner = if(show_left, do: box.bottomLeft, else: "")
    right_corner = if(show_right, do: box.bottomRight, else: "")
    line = String.duplicate(box.bottom, content_width)

    colorize(left_corner <> line <> right_corner, color)
  end

  defp build_vertical_border(char, height, color) do
    colored_char = colorize(char, color)
    lines = for _ <- 1..height, do: colored_char
    Enum.join(lines, "\n")
  end

  defp colorize(text, nil), do: text
  defp colorize(text, color), do: Colorize.colorize(text, color, :foreground)

  defp maybe_dim(text, true), do: Colorize.dim(text)
  defp maybe_dim(text, _), do: text

  defp get_computed_width(yoga_node) when is_map(yoga_node) do
    yoga_node[:width] || 80
  end

  defp get_computed_width(_), do: 80

  defp get_computed_height(yoga_node) when is_map(yoga_node) do
    yoga_node[:height] || 24
  end

  defp get_computed_height(_), do: 24
end
