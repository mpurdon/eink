defmodule Eink.Hooks.UsePaste do
  @moduledoc """
  Hook for handling pasted text.

  When active, bracketed paste mode is enabled and pasted text arrives as
  a single string rather than individual key presses.

  ## Options

  - `:is_active` - Enable/disable paste handling (default: true)

  ## Example

      use_paste(fn text ->
        # Handle pasted text (may contain newlines)
        IO.puts("Pasted: "text)
      end)
  """

  @type handler :: (String.t() -> any())
  @type opts :: [is_active: boolean()]

  @doc """
  Create a paste handler specification.

  Returns a tuple suitable for use in component state.
  """
  @spec use_paste(handler(), opts()) :: {__MODULE__, handler(), opts()}
  def use_paste(handler, opts \\ []) do
    {__MODULE__, handler, opts}
  end

  @doc """
  Check if paste handler is active.
  """
  @spec active?(opts()) :: boolean()
  def active?(opts) do
    Keyword.get(opts, :is_active, true)
  end
end
