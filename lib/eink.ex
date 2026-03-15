defmodule Eink do
  @moduledoc """
  Eink - A modern TUI framework for Elixir.

  Port of Ink (React for CLIs) to Elixir. Build rich terminal user interfaces
  using a declarative component model with flexbox layout.

  ## Components

  - `Eink.Components.Box` - Flexbox container (like `<div>`)
  - `Eink.Components.Text` - Styled text output
  - `Eink.Components.Static` - Permanently rendered output above dynamic content
  - `Eink.Components.Transform` - Apply string transformations to children
  - `Eink.Components.Newline` - Insert line breaks
  - `Eink.Components.Spacer` - Flexible space filler

  ## Hooks

  - `Eink.Hooks.UseInput` - Handle keyboard input
  - `Eink.Hooks.UsePaste` - Handle pasted text
  - `Eink.Hooks.UseApp` - Access app lifecycle (exit, flush)
  - `Eink.Hooks.UseStdin` - Access stdin stream
  - `Eink.Hooks.UseStdout` - Access stdout stream
  - `Eink.Hooks.UseStderr` - Access stderr stream
  - `Eink.Hooks.UseFocus` - Focus management for a component
  - `Eink.Hooks.UseFocusManager` - Programmatic focus control
  - `Eink.Hooks.UseCursor` - Terminal cursor positioning
  - `Eink.Hooks.UseWindowSize` - Track terminal dimensions
  - `Eink.Hooks.UseBoxMetrics` - Measure computed layout metrics
  """

  alias Eink.Render.RenderToString

  @version Mix.Project.config()[:version]

  @spec version() :: String.t()
  def version, do: @version

  @doc """
  Render a component tree to the terminal.

  Returns an instance that can be used to rerender, unmount, or wait for exit.
  """
  @spec render(term(), keyword()) :: {:ok, term()}
  def render(_element, _opts \\ []) do
    {:ok, :not_implemented}
  end

  @doc """
  Render a component tree to a string without terminal interaction.

  Useful for:
  - Generating documentation
  - Writing output to files
  - Testing
  - Any scenario where you need the rendered output without a terminal session

  ## Options

  - `:columns` - terminal width in columns (default: 80)
  - `:rows` - terminal height in rows (default: 24)

  ## Examples

      iex> import Eink.Components.Text
      iex> Eink.render_to_string(text([], "Hello, World!"))
      "Hello, World!"

      iex> import Eink.Components.{Box, Text}
      iex> Eink.render_to_string(box([width: 10], [text([], "Hello")]), columns: 20)
      "Hello     "
  """
  @spec render_to_string(term(), keyword()) :: String.t()
  def render_to_string(element, opts \\ []) do
    RenderToString.render_to_string(element, opts)
  end

  @doc """
  Measure the computed dimensions of a rendered element.
  """
  @spec measure_element(term()) :: %{width: non_neg_integer(), height: non_neg_integer()}
  def measure_element(_element) do
    %{width: 0, height: 0}
  end
end
