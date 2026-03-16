defmodule Eink.Hooks.UseStdin do
  @moduledoc """
  Hook for accessing stdin stream and related utilities.

  Provides access to stdin stream, raw mode settings, and bracketed paste mode.

  ## Returns

  Returns a map with:
  - `:stdin` - The stdin stream/process
  - `:set_raw_mode` - Enable/disable raw mode
  - `:set_bracketed_paste_mode` - Enable/disable bracketed paste mode
  - `:is_raw_mode_supported` - Whether raw mode is supported
  - `:internal_event_emitter` - Event emitter for input events

  ## Example

      %{set_raw_mode: set_raw_mode} = use_stdin()
      set_raw_mode.(true)
  """

  @type result :: %{
          stdin: pid() | nil,
          set_raw_mode: (boolean() -> :ok),
          set_bracketed_paste_mode: (boolean() -> :ok),
          is_raw_mode_supported: boolean()
        }

  @doc """
  Create a stdin hook specification.
  """
  @spec use_stdin() :: {__MODULE__}
  def use_stdin do
    {__MODULE__}
  end

  @doc """
  Get the default result when not in a stdin context.
  """
  @spec default_result() :: result()
  def default_result do
    %{
      stdin: nil,
      set_raw_mode: fn _enabled -> :ok end,
      set_bracketed_paste_mode: fn _enabled -> :ok end,
      is_raw_mode_supported: false
    }
  end
end
