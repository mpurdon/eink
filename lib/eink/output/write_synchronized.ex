defmodule Eink.Output.WriteSynchronized do
  @moduledoc """
  Synchronized output support for flicker-free terminal updates.

  Uses DEC Private Mode 2026 (Begin/End Synchronized Update) sequences
  to prevent terminal from displaying partial frames during complex updates.

  Based on Ink's write-synchronized.ts
  """

  @bsu "\e[?2026h"
  @esu "\e[?2026l"

  @doc "Begin Synchronized Update sequence."
  @spec bsu() :: String.t()
  def bsu, do: @bsu

  @doc "End Synchronized Update sequence."
  @spec esu() :: String.t()
  def esu, do: @esu

  @doc """
  Determines whether synchronized output should be used.

  Returns true when:
  - The stream is a TTY (isTTY == true)
  - AND the application is interactive (or CI detection is not specified)

  Parameters:
  - stream: A stream with `:is_tty` key (typically MockStdout or similar)
  - interactive: Whether the app is interactive (defaults to checking CI environment)
  """
  @spec should_synchronize(map(), boolean() | nil) :: boolean()
  def should_synchronize(stream, interactive \\ nil)

  def should_synchronize(%{is_tty: is_tty}, interactive) when is_tty == true do
    case interactive do
      true -> true
      false -> false
      nil -> not in_ci?()
    end
  end

  def should_synchronize(_stream, _interactive), do: false

  defp in_ci? do
    System.get_env("CI") == "true" or
      System.get_env("CONTINUOUS_INTEGRATION") == "true" or
      System.get_env("GITHUB_ACTIONS") == "true" or
      System.get_env("GITLAB_CI") == "true" or
      System.get_env("CIRCLECI") == "true" or
      System.get_env("TRAVIS") == "true" or
      System.get_env("BUILDKITE") == "true"
  end

  @doc """
  Wraps output with BSU/ESU sequences if synchronization is enabled.

  Returns the wrapped output string.
  """
  @spec wrap_if_synchronized(iodata(), map(), boolean() | nil) :: iodata()
  def wrap_if_synchronized(output, stream, interactive \\ nil) do
    if should_synchronize(stream, interactive) do
      [@bsu, output, @esu]
    else
      output
    end
  end
end
