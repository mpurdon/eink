defmodule Eink.Hooks.HooksTest do
  use ExUnit.Case, async: true

  @tag :pending
  test "useInput ignores input if not active" do
    assert false, "not implemented"
  end

  @tag :pending
  test "useInput handles Ctrl+C when exitOnCtrlC is false" do
    assert false, "not implemented"
  end

  @tag :pending
  test "useInput no MaxListenersExceededWarning with many hooks" do
    assert false, "not implemented"
  end

  @tag :pending
  test "useInput handles Ctrl+C via kitty codepoint-3 when exitOnCtrlC is false" do
    assert false, "not implemented"
  end

  @tag :pending
  test "useStdout writes to stdout" do
    assert false, "not implemented"
  end
end
