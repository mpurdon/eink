defmodule Eink.TestSupport.MockStdin do
  @moduledoc """
  A mock stdin stream for testing.

  Simulates keyboard input and raw mode management,
  similar to Ink's createStdin helper.
  """
  use GenServer

  @type t :: pid()

  defstruct listeners: [],
            raw_mode: false,
            is_tty: true,
            bracketed_paste: false

  @spec start_link(keyword()) :: {:ok, pid()}
  def start_link(opts \\ []) do
    GenServer.start_link(__MODULE__, opts)
  end

  @spec start_link!(keyword()) :: pid()
  def start_link!(opts \\ []) do
    {:ok, pid} = start_link(opts)
    pid
  end

  @doc "Simulate typing / key input."
  @spec emit(pid(), String.t()) :: :ok
  def emit(pid, data) do
    GenServer.call(pid, {:emit, data})
  end

  @doc "Register a listener for input events."
  @spec on_input(pid(), (String.t() -> any())) :: :ok
  def on_input(pid, callback) do
    GenServer.call(pid, {:on_input, callback})
  end

  @spec set_raw_mode(pid(), boolean()) :: :ok
  def set_raw_mode(pid, enabled) do
    GenServer.call(pid, {:set_raw_mode, enabled})
  end

  @spec raw_mode?(pid()) :: boolean()
  def raw_mode?(pid) do
    GenServer.call(pid, :raw_mode?)
  end

  @spec is_tty?(pid()) :: boolean()
  def is_tty?(pid) do
    GenServer.call(pid, :is_tty?)
  end

  @spec set_bracketed_paste(pid(), boolean()) :: :ok
  def set_bracketed_paste(pid, enabled) do
    GenServer.call(pid, {:set_bracketed_paste, enabled})
  end

  # Server callbacks

  @impl true
  def init(opts) do
    {:ok, %__MODULE__{is_tty: Keyword.get(opts, :is_tty, true)}}
  end

  @impl true
  def handle_call({:emit, data}, _from, state) do
    Enum.each(state.listeners, fn callback -> callback.(data) end)
    {:reply, :ok, state}
  end

  def handle_call({:on_input, callback}, _from, state) do
    {:reply, :ok, %{state | listeners: state.listeners ++ [callback]}}
  end

  def handle_call({:set_raw_mode, enabled}, _from, state) do
    {:reply, :ok, %{state | raw_mode: enabled}}
  end

  def handle_call(:raw_mode?, _from, state) do
    {:reply, state.raw_mode, state}
  end

  def handle_call(:is_tty?, _from, state) do
    {:reply, state.is_tty, state}
  end

  def handle_call({:set_bracketed_paste, enabled}, _from, state) do
    {:reply, :ok, %{state | bracketed_paste: enabled}}
  end
end
