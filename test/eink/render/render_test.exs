defmodule Eink.Render.RenderTest do
  use ExUnit.Case, async: false

  # ---------------------------------------------------------------------------
  # Screen erase
  # ---------------------------------------------------------------------------
  describe "screen erase" do
    @tag :pending
    test "does not erase screen when output fits viewport" do
      assert false, "not implemented"
    end

    @tag :pending
    test "does not erase screen where Static is taller than viewport" do
      assert false, "not implemented"
    end

    @tag :pending
    test "erases screen when output taller than viewport" do
      assert false, "not implemented"
    end

    @tag :pending
    test "erases screen where Static exists but interactive part overflows" do
      assert false, "not implemented"
    end

    @tag :pending
    test "erases screen where state changes" do
      assert false, "not implemented"
    end

    @tag :pending
    test "erases screen where state changes in small viewport" do
      assert false, "not implemented"
    end
  end

  # ---------------------------------------------------------------------------
  # Fullscreen
  # ---------------------------------------------------------------------------
  describe "fullscreen" do
    @tag :pending
    test "fullscreen mode does not add extra newline at bottom" do
      assert false, "not implemented"
    end

    @tag :pending
    test "full terminal-size box does not add extra scroll line" do
      assert false, "not implemented"
    end
  end

  # ---------------------------------------------------------------------------
  # Issue #450 fixes
  # ---------------------------------------------------------------------------
  describe "issue #450 fixes" do
    @tag :pending
    test "full-height rerenders do not repeatedly clear terminal" do
      assert false, "not implemented"
    end

    @tag :pending
    test "initial overflowing frame does not clear terminal" do
      assert false, "not implemented"
    end

    @tag :pending
    test "initial full-height frame does not clear terminal" do
      assert false, "not implemented"
    end

    @tag :pending
    test "rows minus 1 rerenders avoid clearTerminal" do
      assert false, "not implemented"
    end

    @tag :pending
    test "full-height rerenders do not clear before unmount" do
      assert false, "not implemented"
    end

    @tag :pending
    test "grow from rows minus 1 to full-height does not clear before unmount" do
      assert false, "not implemented"
    end

    @tag :pending
    test "shrink from full-height to rows minus 1 clears exactly once" do
      assert false, "not implemented"
    end

    @tag :pending
    test "shrink from overflow to rows minus 1 clears exactly once" do
      assert false, "not implemented"
    end

    @tag :pending
    test "Static with shrink from full-height clears exactly once" do
      assert false, "not implemented"
    end

    @tag :pending
    test "non-TTY full-height rerenders never clear terminal" do
      assert false, "not implemented"
    end

    @tag :pending
    test "non-TTY overflow transitions never clear terminal" do
      assert false, "not implemented"
    end

    @tag :pending
    test "viewport shrink into overflow clears once" do
      assert false, "not implemented"
    end

    @tag :pending
    test "non-TTY grow-to-overflow rerender does not clear terminal" do
      assert false, "not implemented"
    end

    @tag :pending
    test "non-TTY child process output is flushed" do
      assert false, "not implemented"
    end

    @tag :pending
    test "full-height rerenders with Static do not repeatedly clear terminal" do
      assert false, "not implemented"
    end
  end

  # ---------------------------------------------------------------------------
  # Core rendering
  # ---------------------------------------------------------------------------
  describe "core rendering" do
    @tag :pending
    test "clears output" do
      assert false, "not implemented"
    end

    @tag :pending
    test "intercepts console methods and displays above output" do
      assert false, "not implemented"
    end

    @tag :pending
    test "rerenders on resize" do
      assert false, "not implemented"
    end

    @tag :pending
    test "throttles renders to maxFps" do
      assert false, "not implemented"
    end

    @tag :pending
    test "outputs renderTime when onRender is passed" do
      assert false, "not implemented"
    end

    @tag :pending
    test "no throttled renders after unmount" do
      assert false, "not implemented"
    end

    @tag :pending
    test "unmount forces pending throttled render" do
      assert false, "not implemented"
    end
  end

  # ---------------------------------------------------------------------------
  # waitUntilExit
  # ---------------------------------------------------------------------------
  describe "waitUntilExit" do
    @tag :pending
    test "rejects waitUntilExit when app exits during synchronous render error" do
      assert false, "not implemented"
    end

    @tag :pending
    test "waitUntilExit resolves after stdout write callback" do
      assert false, "not implemented"
    end

    @tag :pending
    test "waitUntilExit resolves first exit value when duplicate exits happen" do
      assert false, "not implemented"
    end
  end

  # ---------------------------------------------------------------------------
  # waitUntilRenderFlush
  # ---------------------------------------------------------------------------
  describe "waitUntilRenderFlush" do
    @tag :pending
    test "waitUntilRenderFlush resolves after stdout write callback" do
      assert false, "not implemented"
    end

    @tag :pending
    test "waitUntilRenderFlush flushes pending throttled render" do
      assert false, "not implemented"
    end

    @tag :pending
    test "waitUntilRenderFlush resolves when stdout is not writable" do
      assert false, "not implemented"
    end

    @tag :pending
    test "waitUntilRenderFlush waits for rerender write callback" do
      assert false, "not implemented"
    end

    @tag :pending
    test "waitUntilRenderFlush resolves after unmount" do
      assert false, "not implemented"
    end
  end

  # ---------------------------------------------------------------------------
  # Synchronized output
  # ---------------------------------------------------------------------------
  describe "synchronized output" do
    @tag :pending
    test "no bsu/esu when output is unchanged" do
      assert false, "not implemented"
    end

    @tag :pending
    test "no bsu/esu when output and cursor are unchanged" do
      assert false, "not implemented"
    end

    @tag :pending
    test "bsu/esu wraps throttledLog trailing call" do
      assert false, "not implemented"
    end
  end

  # ---------------------------------------------------------------------------
  # Unmount safety
  # ---------------------------------------------------------------------------
  describe "unmount safety" do
    @tag :pending
    test "unmount does not write to ended stdout stream" do
      assert false, "not implemented"
    end

    @tag :pending
    test "unmount cancels pending throttled log writes when stdout is ended" do
      assert false, "not implemented"
    end

    @tag :pending
    test "unmount cancels pending throttled render when stdout is ended" do
      assert false, "not implemented"
    end
  end
end
