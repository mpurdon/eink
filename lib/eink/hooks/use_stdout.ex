defmodule Eink.Hooks.UseStdout do
  @moduledoc """
  Hook for accessing stdout stream.

  Provides access to the stdout stream and its properties.

  ## Returns

  Returns a map with:
  - `:write` - Write to stdout
  - `:columns` - Terminal width in columns
  - `:rows` - Terminal height in rows
  - `:is_tty` - Whether stdout is a TTY

  ## Example

      %{columns: columns, rows: rows} = use_stdout()
      # Use dimensions for layout
  """

  @type result :: %{
          write: (iodata() -> :ok),
          columns: non_neg_integer(),
          rows: non_neg_integer(),
          is_tty: boolean()
        }

  @doc """
  Create a stdout hook specification.
  """
  @spec use_stdout() :: {__MODULE__}
  def use_stdout do
    {__MODULE__}
  end

  @doc """
  Get the default result when not in a stdout context.
  """
  @spec default_result() :: result()
  def default_result do
    %{
      write: fn _data -> :ok end,
      columns: 80,
      rows: 24,
      is_tty: false
    }
  end
end
