defmodule Eink.Hooks.UsePasteTest do
  use ExUnit.Case, async: true

  @tag :pending
  test "receives bracketed paste as single text blob" do
    assert false, "not implemented"
  end

  @tag :pending
  test "paste content with escape sequences is delivered verbatim" do
    assert false, "not implemented"
  end

  @tag :pending
  test "useInput does not receive bracketed paste content" do
    assert false, "not implemented"
  end

  @tag :pending
  test "multiple simultaneous hooks both receive the same paste event" do
    assert false, "not implemented"
  end
end
