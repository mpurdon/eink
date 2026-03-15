defmodule Eink.Hooks.UseInputTest do
  use ExUnit.Case, async: true

  @tag :pending
  test "handles lowercase character" do
    assert false, "not implemented"
  end

  @tag :pending
  test "handles uppercase character" do
    assert false, "not implemented"
  end

  @tag :pending
  test "carriage return is not counted as uppercase" do
    assert false, "not implemented"
  end

  @tag :pending
  test "handles pasted carriage return" do
    assert false, "not implemented"
  end

  @tag :pending
  test "handles pasted tab" do
    assert false, "not implemented"
  end

  @tag :pending
  test "receives bracketed paste when no usePaste handler is active" do
    assert false, "not implemented"
  end

  @tag :pending
  test "handles escape" do
    assert false, "not implemented"
  end

  @tag :pending
  test "handles ctrl modifier" do
    assert false, "not implemented"
  end

  @tag :pending
  test "handles meta modifier" do
    assert false, "not implemented"
  end

  @tag :pending
  test "flushes ESC[ prefix as literal input" do
    assert false, "not implemented"
  end

  @tag :pending
  test "handles meta + O with pending flush" do
    assert false, "not implemented"
  end

  @tag :pending
  test "handles tab" do
    assert false, "not implemented"
  end

  @tag :pending
  test "handles shift + tab" do
    assert false, "not implemented"
  end

  @tag :pending
  test "handles backspace" do
    assert false, "not implemented"
  end

  @tag :pending
  test "handles delete" do
    assert false, "not implemented"
  end

  @tag :pending
  test "handles remove (delete)" do
    assert false, "not implemented"
  end

  @tag :pending
  test "handles option + return (macOS)" do
    assert false, "not implemented"
  end

  @tag :pending
  test "discrete priority keeps states in sync with useTransition during rapid input" do
    assert false, "not implemented"
  end
end
