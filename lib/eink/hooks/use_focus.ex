defmodule Eink.Hooks.UseFocus do
  @moduledoc """
  Hook for managing focus state of a component.

  Components using this hook become focusable via Tab/Shift+Tab navigation.

  ## Options

  - `:is_active` - Enable/disable this focusable element (default: true)
  - `:auto_focus` - Auto-focus if no element is currently focused (default: false)
  - `:id` - Custom ID for programmatic focus control

  ## Returns

  Returns a map with:
  - `:is_focused` - Whether this component is currently focused
  - `:focus` - Function to programmatically focus another component by ID

  ## Example

      %{is_focused: is_focused} = use_focus(auto_focus: true)

      if is_focused do
        # Render focused state
      end
  """

  @type opts :: [
          is_active: boolean(),
          auto_focus: boolean(),
          id: String.t() | nil
        ]

  @type result :: %{
          is_focused: boolean(),
          focus: (String.t() -> :ok) | nil
        }

  @doc """
  Create a focus hook specification.
  """
  @spec use_focus(opts()) :: {__MODULE__, opts()}
  def use_focus(opts \\ []) do
    {__MODULE__, opts}
  end

  @doc """
  Generate a random ID for focus tracking.
  """
  @spec generate_id() :: String.t()
  def generate_id do
    :crypto.strong_rand_bytes(4) |> Base.encode16(case: :lower)
  end

  @doc """
  Get the default result when not in a focus context.
  """
  @spec default_result() :: result()
  def default_result do
    %{is_focused: false, focus: nil}
  end
end
