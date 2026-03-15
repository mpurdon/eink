defmodule Eink.Output.TerminalResizeTest do
  use ExUnit.Case, async: false

  @tag :pending
  test "useWindowSize returns current terminal dimensions and updates on resize" do
    assert false, "not implemented"
  end

  @tag :pending
  test "useWindowSize removes resize listener on unmount" do
    assert false, "not implemented"
  end

  @tag :pending
  test "useWindowSize does not crash when resize fires after unmount" do
    assert false, "not implemented"
  end

  @tag :pending
  test "useWindowSize falls back to positive column count when stdout.columns is 0" do
    assert false, "not implemented"
  end

  @tag :pending
  test "useWindowSize falls back to terminal-size rows when stdout.rows is missing" do
    assert false, "not implemented"
  end

  @tag :pending
  test "clears screen when terminal width decreases" do
    assert false, "not implemented"
  end

  @tag :pending
  test "no screen clear when terminal width increases" do
    assert false, "not implemented"
  end

  @tag :pending
  test "consecutive width decreases trigger screen clear each time" do
    assert false, "not implemented"
  end

  @tag :pending
  test "width decrease clears lastOutput to force rerender" do
    assert false, "not implemented"
  end
end
