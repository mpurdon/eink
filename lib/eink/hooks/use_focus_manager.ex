defmodule Eink.Hooks.UseFocusManager do
  @moduledoc """
  Hook for programmatic focus management.

  Provides methods to enable/disable focus handling and navigate between
  focusable components.

  ## Returns

  Returns a map with:
  - `:enable_focus` - Enable focus management
  - `:disable_focus` - Disable focus management
  - `:focus_next` - Move focus to next component
  - `:focus_previous` - Move focus to previous component
  - `:focus` - Focus a specific component by ID
  - `:active_id` - ID of currently focused component (or nil)

  ## Example

      %{focus_next: focus_next, active_id: active_id} = use_focus_manager()

      # Move focus programmatically
      focus_next.()
  """

  @type result :: %{
          enable_focus: (-> :ok),
          disable_focus: (-> :ok),
          focus_next: (-> :ok),
          focus_previous: (-> :ok),
          focus: (String.t() -> :ok),
          active_id: String.t() | nil
        }

  @doc """
  Create a focus manager hook specification.
  """
  @spec use_focus_manager() :: {__MODULE__}
  def use_focus_manager do
    {__MODULE__}
  end

  @doc """
  Get the default result when not in a focus context.
  """
  @spec default_result() :: result()
  def default_result do
    %{
      enable_focus: fn -> :ok end,
      disable_focus: fn -> :ok end,
      focus_next: fn -> :ok end,
      focus_previous: fn -> :ok end,
      focus: fn _id -> :ok end,
      active_id: nil
    }
  end
end
