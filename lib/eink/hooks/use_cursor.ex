defmodule Eink.Hooks.UseCursor do
  @moduledoc """
  Hook for controlling terminal cursor position.

  Useful for IME support where the composing character is displayed at
  the cursor location.

  ## Returns

  Returns a map with:
  - `:set_cursor_position` - Set cursor position (or nil to hide)

  ## Example

      %{set_cursor_position: set_cursor_position} = use_cursor()
      # Position cursor at row 5, column 10
      set_cursor_position.({5, 10})
      # Hide cursor
      set_cursor_position.(nil)
  """

  @type position :: {non_neg_integer(), non_neg_integer()}
  @type result :: %{
          set_cursor_position: (position() | nil -> :ok)
        }

  @doc """
  Create a cursor hook specification.
  """
  @spec use_cursor() :: {__MODULE__}
  def use_cursor do
    {__MODULE__}
  end

  @doc """
  Get the default result when not in a cursor context.
  """
  @spec default_result() :: result()
  def default_result do
    %{set_cursor_position: fn _pos -> :ok end}
  end
end
