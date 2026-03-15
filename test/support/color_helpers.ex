defmodule Eink.TestSupport.ColorHelpers do
  @moduledoc """
  Helpers for forcing ANSI color output in tests,
  similar to Ink's force-colors helper.
  """

  @doc "Enable full color support for deterministic test output."
  @spec enable_test_colors() :: :ok
  def enable_test_colors do
    Application.put_env(:elixir, :ansi_enabled, true)
    :ok
  end

  @doc "Restore automatic color detection."
  @spec disable_test_colors() :: :ok
  def disable_test_colors do
    Application.delete_env(:elixir, :ansi_enabled)
    :ok
  end
end
