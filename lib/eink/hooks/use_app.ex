defmodule Eink.Hooks.UseApp do
  @moduledoc """
  Hook for accessing app lifecycle methods.

  Provides methods to control the app lifecycle like exiting or waiting
  for render flush.

  ## Returns

  Returns a map with:
  - `:exit` - Exit the application
  - `:wait_until_exit` - Wait until app exits
  - `:wait_until_render_flush` - Wait until current render flushes

  ## Example

      %{exit: exit} = use_app()

      use_input(fn input, _key ->
        if input == "q" do
          exit.()
        end
      end)
  """

  @type result :: %{
          exit: (-> :ok),
          wait_until_exit: (-> :ok),
          wait_until_render_flush: (-> :ok)
        }

  @doc """
  Create an app hook specification.
  """
  @spec use_app() :: {__MODULE__}
  def use_app do
    {__MODULE__}
  end

  @doc """
  Get the default result when not in an app context.
  """
  @spec default_result() :: result()
  def default_result do
    %{
      exit: fn -> :ok end,
      wait_until_exit: fn -> :ok end,
      wait_until_render_flush: fn -> :ok end
    }
  end
end
