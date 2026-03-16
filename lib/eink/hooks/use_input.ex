defmodule Eink.Hooks.UseInput do
  @moduledoc """
  Hook for handling keyboard input.

  Similar to React's `useEffect` but for keyboard events. The handler receives
  the input string and a key map with modifier information.

  ## Options

  - `:is_active` - Enable/disable input handling (default: true)

  ## Key Map

  The key map contains:
  - `:up_arrow` - Up arrow pressed
  - `:down_arrow` - Down arrow pressed
  - `:left_arrow` - Left arrow pressed
  - `:right_arrow` - Right arrow pressed
  - `:page_down` - Page Down pressed
  - `:page_up` - Page Up pressed
  - `:home` - Home key pressed
  - `:end` - End key pressed
  - `:return` - Enter/Return pressed
  - `:escape` - Escape pressed
  - `:ctrl` - Ctrl modifier active
  - `:shift` - Shift modifier active
  - `:tab` - Tab pressed
  - `:backspace` - Backspace pressed
  - `:delete` - Delete pressed
  - `:meta` - Meta/Option modifier active
  - `:super` - Super/Cmd modifier (kitty protocol)
  - `:hyper` - Hyper modifier (kitty protocol)
  - `:caps_lock` - Caps Lock active (kitty protocol)
  - `:num_lock` - Num Lock active (kitty protocol)
  - `:event_type` - Key event type (kitty protocol): :press, :repeat, :release

  ## Example

      use_input(fn input, key ->
        if input == "q" do
          # Handle 'q' key
        end

        if key.left_arrow do
          # Handle left arrow
        end
      end)
  """

  @type key :: %{
          up_arrow: boolean(),
          down_arrow: boolean(),
          left_arrow: boolean(),
          right_arrow: boolean(),
          page_down: boolean(),
          page_up: boolean(),
          home: boolean(),
          end: boolean(),
          return: boolean(),
          escape: boolean(),
          ctrl: boolean(),
          shift: boolean(),
          tab: boolean(),
          backspace: boolean(),
          delete: boolean(),
          meta: boolean(),
          super: boolean(),
          hyper: boolean(),
          caps_lock: boolean(),
          num_lock: boolean(),
          event_type: :press | :repeat | :release | nil
        }

  @type handler :: (String.t(), key() -> any())
  @type opts :: [is_active: boolean()]

  @default_key %{
    up_arrow: false,
    down_arrow: false,
    left_arrow: false,
    right_arrow: false,
    page_down: false,
    page_up: false,
    home: false,
    end: false,
    return: false,
    escape: false,
    ctrl: false,
    shift: false,
    tab: false,
    backspace: false,
    delete: false,
    meta: false,
    super: false,
    hyper: false,
    caps_lock: false,
    num_lock: false,
    event_type: nil
  }

  @doc """
  Create an input handler specification.

  Returns a tuple suitable for use in component state.
  """
  @spec use_input(handler(), opts()) :: {__MODULE__, handler(), opts()}
  def use_input(handler, opts \\ []) do
    {__MODULE__, handler, opts}
  end

  @doc """
  Get the default key map.
  """
  @spec default_key() :: key()
  def default_key, do: @default_key

  @doc """
  Check if input handler is active.
  """
  @spec active?(opts()) :: boolean()
  def active?(opts) do
    Keyword.get(opts, :is_active, true)
  end
end
