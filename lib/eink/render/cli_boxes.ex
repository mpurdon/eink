defmodule Eink.Render.CliBoxes do
  @moduledoc """
  Box drawing characters for terminal borders.

  Based on npm's cli-boxes package.
  """

  @type border_chars :: %{
          topLeft: String.t(),
          top: String.t(),
          topRight: String.t(),
          left: String.t(),
          right: String.t(),
          bottomLeft: String.t(),
          bottom: String.t(),
          bottomRight: String.t()
        }

  @boxes %{
    single: %{
      topLeft: "┌",
      top: "─",
      topRight: "┐",
      left: "│",
      right: "│",
      bottomLeft: "└",
      bottom: "─",
      bottomRight: "┘"
    },
    double: %{
      topLeft: "╔",
      top: "═",
      topRight: "╗",
      left: "║",
      right: "║",
      bottomLeft: "╚",
      bottom: "═",
      bottomRight: "╝"
    },
    round: %{
      topLeft: "╭",
      top: "─",
      topRight: "╮",
      left: "│",
      right: "│",
      bottomLeft: "╰",
      bottom: "─",
      bottomRight: "╯"
    },
    bold: %{
      topLeft: "┏",
      top: "━",
      topRight: "┓",
      left: "┃",
      right: "┃",
      bottomLeft: "┗",
      bottom: "━",
      bottomRight: "┛"
    },
    singleDouble: %{
      topLeft: "╓",
      top: "─",
      topRight: "╖",
      left: "║",
      right: "║",
      bottomLeft: "╙",
      bottom: "─",
      bottomRight: "╜"
    },
    doubleSingle: %{
      topLeft: "╒",
      top: "═",
      topRight: "╕",
      left: "│",
      right: "│",
      bottomLeft: "╘",
      bottom: "═",
      bottomRight: "╛"
    },
    classic: %{
      topLeft: "+",
      top: "-",
      topRight: "+",
      left: "|",
      right: "|",
      bottomLeft: "+",
      bottom: "-",
      bottomRight: "+"
    }
  }

  @spec get(atom() | map()) :: border_chars()
  def get(style) when is_atom(style) do
    Map.get(@boxes, style, @boxes.single)
  end

  def get(style) when is_map(style) do
    style
  end
end
