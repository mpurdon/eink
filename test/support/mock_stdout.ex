defmodule Eink.TestSupport.MockStdout do
  @moduledoc """
  A mock stdout stream for testing.

  Captures all writes and provides access to the last frame
  and full write history, similar to Ink's createStdout helper.
  """
  use Agent

  @type t :: pid()

  @spec start_link(keyword()) :: {:ok, pid()}
  def start_link(opts \\ []) do
    columns = Keyword.get(opts, :columns, 100)
    is_tty = Keyword.get(opts, :is_tty, true)

    Agent.start_link(fn ->
      %{
        writes: [],
        columns: columns,
        rows: Keyword.get(opts, :rows, 24),
        is_tty: is_tty
      }
    end)
  end

  @spec start_link!(keyword()) :: pid()
  def start_link!(opts \\ []) do
    {:ok, pid} = start_link(opts)
    pid
  end

  @spec write(pid(), iodata()) :: :ok
  def write(pid, data) do
    Agent.update(pid, fn state ->
      %{state | writes: state.writes ++ [IO.iodata_to_binary(data)]}
    end)
  end

  @doc "Returns the last written frame."
  @spec get(pid()) :: String.t() | nil
  def get(pid) do
    Agent.get(pid, fn state ->
      List.last(state.writes)
    end)
  end

  @doc "Returns all written frames."
  @spec get_writes(pid()) :: [String.t()]
  def get_writes(pid) do
    Agent.get(pid, fn state -> state.writes end)
  end

  @spec columns(pid()) :: non_neg_integer()
  def columns(pid) do
    Agent.get(pid, fn state -> state.columns end)
  end

  @spec rows(pid()) :: non_neg_integer()
  def rows(pid) do
    Agent.get(pid, fn state -> state.rows end)
  end

  @spec is_tty?(pid()) :: boolean()
  def is_tty?(pid) do
    Agent.get(pid, fn state -> state.is_tty end)
  end

  @spec set_columns(pid(), non_neg_integer()) :: :ok
  def set_columns(pid, columns) do
    Agent.update(pid, fn state -> %{state | columns: columns} end)
  end

  @spec set_rows(pid(), non_neg_integer()) :: :ok
  def set_rows(pid, rows) do
    Agent.update(pid, fn state -> %{state | rows: rows} end)
  end

  @spec reset(pid()) :: :ok
  def reset(pid) do
    Agent.update(pid, fn state -> %{state | writes: []} end)
  end
end
