defmodule Eink.Hooks.UseWindowSize do
  @moduledoc """
  Hook for tracking terminal window dimensions.

  Re-renders the component when the terminal is resized.

  ## Returns

  Returns a map with:
  - `:columns` - Terminal width in columns
  - `:rows` - Terminal height in rows

  ## Example

      %{columns: columns, rows: rows} = use_window_size()
      # Layout based on current dimensions
  """

  @type result :: %{
          columns: non_neg_integer(),
          rows: non_neg_integer()
        }

  @doc """
  Create a window size hook specification.
  """
  @spec use_window_size() :: {__MODULE__}
  def use_window_size do
    {__MODULE__}
  end

  @doc """
  Get the default result when not in a window context.
  """
  @spec default_result() :: result()
  def default_result do
    %{columns: 80, rows: 24}
  end
end
