defmodule Eink.TestSupport.Renderer do
  @moduledoc """
  Test rendering harness for Eink components.

  Provides render/rerender/unmount lifecycle and output capture,
  similar to Ink's test-renderer helper.
  """

  alias Eink.TestSupport.MockStdout
  alias Eink.TestSupport.MockStdin

  @type render_opts :: [
          columns: non_neg_integer(),
          rows: non_neg_integer(),
          is_tty: boolean()
        ]

  @type instance :: %{
          stdout: pid(),
          stdin: pid(),
          instance: term()
        }

  @doc "Render an element tree and return a test instance."
  @spec render(term(), render_opts()) :: instance()
  def render(element, opts \\ []) do
    stdout = MockStdout.start_link!(Keyword.take(opts, [:columns, :rows, :is_tty]))
    stdin = MockStdin.start_link!(Keyword.take(opts, [:is_tty]))

    {:ok, inst} = Eink.render(element, stdout: stdout, stdin: stdin, debug: true)

    %{
      stdout: stdout,
      stdin: stdin,
      instance: inst
    }
  end

  @doc "Get the current rendered output."
  @spec get_output(instance()) :: String.t() | nil
  def get_output(%{stdout: stdout}) do
    MockStdout.get(stdout)
  end

  @doc "Get all rendered frames."
  @spec get_writes(instance()) :: [String.t()]
  def get_writes(%{stdout: stdout}) do
    MockStdout.get_writes(stdout)
  end

  @doc "Render to a string directly (one-shot)."
  @spec render_to_string(term(), render_opts()) :: String.t()
  def render_to_string(element, opts \\ []) do
    columns = Keyword.get(opts, :columns, 100)
    Eink.render_to_string(element, columns: columns)
  end
end
