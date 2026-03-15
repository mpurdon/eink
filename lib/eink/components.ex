defmodule Eink.Components do
  @moduledoc """
  Core UI components for Eink.

  This module provides imports for all built-in components.
  Import this module to use Box, Text, Static, Transform, Newline, and Spacer.

  ## Components

  - `Box` - Flexbox container (like `<div style="display: flex">`)
  - `Text` - Styled text output
  - `Static` - Permanently rendered output above dynamic content
  - `Transform` - Apply string transformations to children
  - `Newline` - Insert line breaks
  - `Spacer` - Flexible space filler

  ## Usage

      import Eink.Components

      box([flex_direction: :column, padding: 1],
        text([color: "green", bold: true],
          "Hello, World!"
        ),
        box([flex_direction: :row],
          text([], "Left"),
          spacer([]),
          text([], "Right")
        )
      )

  ## Re-exported Functions

  Each component module provides its own function with the same name (lowercase):

  - `box/2` - Creates a Box element
  - `text/2` - Creates a Text element
  - `static/2` - Creates a Static element
  - `transform/2` - Creates a Transform element
  - `newline/1` - Creates a Newline text node
  - `spacer/1` - Creates a Spacer element
  """

  alias Eink.Components.Box
  alias Eink.Components.Text
  alias Eink.Components.Static
  alias Eink.Components.Transform
  alias Eink.Components.Newline
  alias Eink.Components.Spacer

  @doc """
  Creates a Box component - the essential layout container.

  See `Eink.Components.Box` for full documentation.
  """
  defdelegate box(opts \\ [], children \\ []), to: Box

  @doc """
  Creates a Text component for styled text output.

  See `Eink.Components.Text` for full documentation.
  """
  defdelegate text(opts \\ [], children \\ []), to: Text

  @doc """
  Creates a Static component for permanently rendered output.

  See `Eink.Components.Static` for full documentation.
  """
  defdelegate static(opts \\ [], render_fn), to: Static

  @doc """
  Creates a Transform component for string transformations.

  See `Eink.Components.Transform` for full documentation.
  """
  defdelegate transform(opts \\ [], children \\ []), to: Transform

  @doc """
  Creates a Newline text node.

  See `Eink.Components.Newline` for full documentation.
  """
  defdelegate newline(opts \\ []), to: Newline

  @doc """
  Creates a Spacer component.

  See `Eink.Components.Spacer` for full documentation.
  """
  defdelegate spacer(opts \\ []), to: Spacer
end
