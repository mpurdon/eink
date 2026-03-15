defmodule Eink.Input.AnsiTokenizerTest do
  use ExUnit.Case, async: true

  @tag :pending
  test "tokenizes plain text" do
    assert false, "not implemented"
  end

  @tag :pending
  test "tokenizes ESC CSI SGR sequence" do
    assert false, "not implemented"
  end

  @tag :pending
  test "tokenizes C1 CSI sequence" do
    assert false, "not implemented"
  end

  @tag :pending
  test "tokenizes OSC control string with ST terminator" do
    assert false, "not implemented"
  end

  @tag :pending
  test "tokenizes tmux DCS passthrough as one control string token" do
    assert false, "not implemented"
  end

  @tag :pending
  test "tokenizes incomplete CSI as invalid and stops" do
    assert false, "not implemented"
  end

  @tag :pending
  test "tokenizes incomplete ESC intermediate sequence as invalid and stops" do
    assert false, "not implemented"
  end

  @tag :pending
  test "ignores lone ESC before non-final byte" do
    assert false, "not implemented"
  end

  @tag :pending
  test "tokenizes ESC ST sequence as ESC token" do
    assert false, "not implemented"
  end

  @tag :pending
  test "tokenizes C1 OSC with C1 ST terminator" do
    assert false, "not implemented"
  end

  @tag :pending
  test "tokenizes C1 OSC with ESC ST terminator" do
    assert false, "not implemented"
  end

  @tag :pending
  test "tokenizes C1 SGR CSI sequence" do
    assert false, "not implemented"
  end

  @tag :pending
  test "tokenizes incomplete C1 CSI as invalid and stops" do
    assert false, "not implemented"
  end

  @tag :pending
  test "tokenizes incomplete C1 OSC as invalid and stops" do
    assert false, "not implemented"
  end

  @tag :pending
  test "tokenizes DCS with BEL in payload until ST terminator" do
    assert false, "not implemented"
  end

  @tag :pending
  test "tokenizes C1 OSC control string with BEL terminator" do
    assert false, "not implemented"
  end

  @tag :pending
  test "tokenizes ESC SOS control string with ST terminator" do
    assert false, "not implemented"
  end

  @tag :pending
  test "tokenizes ESC SOS control string with C1 ST terminator" do
    assert false, "not implemented"
  end

  @tag :pending
  test "tokenizes C1 SOS control string with C1 ST terminator" do
    assert false, "not implemented"
  end

  @tag :pending
  test "tokenizes C1 SOS control string with ESC ST terminator" do
    assert false, "not implemented"
  end

  @tag :pending
  test "tokenizes ESC SOS with BEL terminator as invalid and stops" do
    assert false, "not implemented"
  end

  @tag :pending
  test "tokenizes C1 SOS with BEL terminator as invalid and stops" do
    assert false, "not implemented"
  end

  @tag :pending
  test "tokenizes incomplete C1 SOS as invalid and stops" do
    assert false, "not implemented"
  end

  @tag :pending
  test "tokenizes incomplete ESC SOS as invalid and stops" do
    assert false, "not implemented"
  end

  @tag :pending
  test "tokenizes SOS with escaped ESC in payload until final ST terminator" do
    assert false, "not implemented"
  end

  @tag :pending
  test "tokenizes standalone C1 controls as c1 tokens" do
    assert false, "not implemented"
  end
end
