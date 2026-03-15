defmodule Eink.Input.InputParserTest do
  use ExUnit.Case, async: true

  alias Eink.Input.InputParser

  describe "basic parsing" do
    test "passes through plain text chunks" do
      parser = InputParser.new()
      {_parser, events} = InputParser.push(parser, "hello")
      assert events == ["hello"]
    end

    test "keeps plain text and control sequences separate" do
      parser = InputParser.new()
      {_parser, events} = InputParser.push(parser, "hello\x1B[Aworld")
      assert events == ["hello", "\x1B[A", "world"]
    end

    test "parses multiple standard CSI keys in one chunk" do
      parser = InputParser.new()
      {_parser, events} = InputParser.push(parser, "\x1B[A\x1B[B\x1B[C")
      assert events == ["\x1B[A", "\x1B[B", "\x1B[C"]
    end

    test "parses CSI sequences with parameters" do
      parser = InputParser.new()
      {_parser, events} = InputParser.push(parser, "\x1B[1;5A\x1B[5~\x1B[6~")
      assert events == ["\x1B[1;5A", "\x1B[5~", "\x1B[6~"]
    end

    test "parses kitty protocol sequence as one key event" do
      parser = InputParser.new()
      {_parser, events} = InputParser.push(parser, "\x1B[97;1u")
      assert events == ["\x1B[97;1u"]
    end

    test "parses SS3 sequences as one key event" do
      parser = InputParser.new()
      {_parser, events} = InputParser.push(parser, "\x1BOP")
      assert events == ["\x1BOP"]
    end

    test "does not consume following escape as SS3 final byte" do
      parser = InputParser.new()
      {_parser, events} = InputParser.push(parser, "\x1BO\x1B[A")
      assert events == ["\x1BO", "\x1B[A"]
    end

    test "parses meta+CSI sequence with double escape" do
      parser = InputParser.new()
      {_parser, events} = InputParser.push(parser, "\x1B\x1B[A")
      assert events == ["\x1B\x1B[A"]
    end

    test "parses escaped printable code points" do
      parser = InputParser.new()
      {_parser, events} = InputParser.push(parser, "\x1Ba")
      assert events == ["\x1Ba"]
    end

    test "parses escaped supplementary code points" do
      parser = InputParser.new()
      {_parser, events} = InputParser.push(parser, "\x1B😀")
      assert events == ["\x1B😀"]
    end
  end

  describe "legacy sequences" do
    test "preserves legacy ESC[[... sequences in a mixed chunk" do
      parser = InputParser.new()
      {_parser, events} = InputParser.push(parser, "\x1B[[A\x1B[B")
      assert events == ["\x1B[[A", "\x1B[B"]
    end

    test "preserves legacy ESC[[... sequences across chunks" do
      parser = InputParser.new()
      {parser, events1} = InputParser.push(parser, "\x1B[[")
      {parser, events2} = InputParser.push(parser, "A")
      {parser, events3} = InputParser.push(parser, "\x1B[B")
      assert events1 == []
      assert events2 == ["\x1B[[A"]
      assert events3 == ["\x1B[B"]
    end

    test "parses legacy and standard CSI sequences mixed together" do
      parser = InputParser.new()
      {_parser, events} = InputParser.push(parser, "\x1B[[A\x1B[B\x1B[[5~")
      assert events == ["\x1B[[A", "\x1B[B", "\x1B[[5~"]
    end
  end

  describe "pending state" do
    test "holds incomplete CSI sequence until final byte arrives" do
      parser = InputParser.new()
      {parser, events1} = InputParser.push(parser, "\x1B[")
      assert events1 == []
      assert InputParser.has_pending_escape?(parser)
      {parser, events2} = InputParser.push(parser, "A")
      assert events2 == ["\x1B[A"]
      refute InputParser.has_pending_escape?(parser)
    end

    test "holds incomplete legacy ESC[[... sequence until final byte" do
      parser = InputParser.new()
      {parser, events1} = InputParser.push(parser, "\x1B[[")
      assert events1 == []
      {parser, events2} = InputParser.push(parser, "A")
      assert events2 == ["\x1B[[A"]
    end

    test "holds incomplete SS3 sequence until final byte arrives" do
      parser = InputParser.new()
      {parser, events1} = InputParser.push(parser, "\x1BO")
      assert events1 == []
      {parser, events2} = InputParser.push(parser, "P")
      assert events2 == ["\x1BOP"]
    end

    test "holds incomplete double-escape CSI sequence until final byte" do
      parser = InputParser.new()
      {parser, events1} = InputParser.push(parser, "\x1B\x1B[")
      assert events1 == []
      {parser, events2} = InputParser.push(parser, "A")
      assert events2 == ["\x1B\x1B[A"]
    end

    test "keeps pending plain escape and can flush it" do
      parser = InputParser.new()
      {parser, events1} = InputParser.push(parser, "\x1B")
      assert events1 == []
      assert InputParser.has_pending_escape?(parser)
      {parser, flushed} = InputParser.flush_pending_escape(parser)
      assert flushed == "\x1B"
      refute InputParser.has_pending_escape?(parser)
    end

    test "flushes pending CSI prefix as literal input" do
      parser = InputParser.new()
      {parser, events1} = InputParser.push(parser, "\x1B[")
      assert events1 == []
      {parser, flushed} = InputParser.flush_pending_escape(parser)
      assert flushed == "\x1B["
    end

    test "reset clears pending input state" do
      parser = InputParser.new()
      {parser, _events} = InputParser.push(parser, "\x1B[")
      parser = InputParser.reset(parser)
      refute InputParser.has_pending_escape?(parser)
    end
  end

  describe "edge cases" do
    test "treats invalid CSI continuation as escaped code point plus plain text" do
      parser = InputParser.new()
      {_parser, events} = InputParser.push(parser, "\x1B[\n")
      assert events == ["\x1B[", "\n"]
    end

    test "parses mixed text and many key events in one read" do
      parser = InputParser.new()
      {_parser, events} = InputParser.push(parser, "a\x1B[Ab\x1B[Bc")
      assert events == ["a", "\x1B[A", "b", "\x1B[B", "c"]
    end

    test "flushes pending SS3 prefix as literal input" do
      parser = InputParser.new()
      {parser, events} = InputParser.push(parser, "\x1BO")
      assert events == []
      {parser, flushed} = InputParser.flush_pending_escape(parser)
      assert flushed == "\x1BO"
    end

    test "flushes pending legacy CSI prefix as literal input" do
      parser = InputParser.new()
      {parser, events} = InputParser.push(parser, "\x1B[[")
      assert events == []
      {parser, flushed} = InputParser.flush_pending_escape(parser)
      assert flushed == "\x1B[["
    end

    test "parses meta+SS3 sequence with double escape" do
      parser = InputParser.new()
      {_parser, events} = InputParser.push(parser, "\x1B\x1BOP")
      assert events == ["\x1B\x1BOP"]
    end

    test "holds incomplete double-escape SS3 sequence until final byte" do
      parser = InputParser.new()
      {parser, events1} = InputParser.push(parser, "\x1B\x1BO")
      assert events1 == []
      {parser, events2} = InputParser.push(parser, "P")
      assert events2 == ["\x1B\x1BOP"]
    end

    test "emits double escape as single event for non-control character" do
      parser = InputParser.new()
      {_parser, events} = InputParser.push(parser, "\x1B\x1Ba")
      assert events == ["\x1B\x1B", "a"]
    end

    test "empty chunk produces no events" do
      parser = InputParser.new()
      {_parser, events} = InputParser.push(parser, "")
      assert events == []
    end

    test "empty chunk does not disturb pending state" do
      parser = InputParser.new()
      {parser, _events} = InputParser.push(parser, "\x1B[")
      {parser, events} = InputParser.push(parser, "")
      assert events == []
      assert InputParser.has_pending_escape?(parser)
    end

    test "plain text followed by incomplete escape holds escape as pending" do
      parser = InputParser.new()
      {parser, events} = InputParser.push(parser, "hello\x1B")
      assert events == ["hello"]
      assert InputParser.has_pending_escape?(parser)
    end
  end

  describe "delete/backspace splitting" do
    test "splits batched delete characters into individual events" do
      parser = InputParser.new()
      {_parser, events} = InputParser.push(parser, "\x7F\x7F\x7F")
      assert events == ["\x7F", "\x7F", "\x7F"]
    end

    test "splits batched backspace characters into individual events" do
      parser = InputParser.new()
      {_parser, events} = InputParser.push(parser, "\x08\x08\x08")
      assert events == ["\x08", "\x08", "\x08"]
    end

    test "splits mixed delete and backspace characters" do
      parser = InputParser.new()
      {_parser, events} = InputParser.push(parser, "\x7F\x08\x7F")
      assert events == ["\x7F", "\x08", "\x7F"]
    end

    test "splits mixed printable text and delete characters" do
      parser = InputParser.new()
      {_parser, events} = InputParser.push(parser, "abc\x7Fdef")
      assert events == ["abc", "\x7F", "def"]
    end

    test "single delete character preserved as individual event" do
      parser = InputParser.new()
      {_parser, events} = InputParser.push(parser, "\x7F")
      assert events == ["\x7F"]
    end

    test "single backspace character preserved as individual event" do
      parser = InputParser.new()
      {_parser, events} = InputParser.push(parser, "\x08")
      assert events == ["\x08"]
    end

    test "splits trailing delete from text" do
      parser = InputParser.new()
      {_parser, events} = InputParser.push(parser, "hello\x7F")
      assert events == ["hello", "\x7F"]
    end

    test "splits delete characters before escape sequences" do
      parser = InputParser.new()
      {_parser, events} = InputParser.push(parser, "\x7F\x7F\x1B[A")
      assert events == ["\x7F", "\x7F", "\x1B[A"]
    end

    test "splits delete characters after escape sequences" do
      parser = InputParser.new()
      {_parser, events} = InputParser.push(parser, "\x1B[A\x7F\x7F")
      assert events == ["\x1B[A", "\x7F", "\x7F"]
    end

    test "splits delete characters between escape sequences" do
      parser = InputParser.new()
      {_parser, events} = InputParser.push(parser, "\x1B[A\x7F\x7F\x1B[B")
      assert events == ["\x1B[A", "\x7F", "\x7F", "\x1B[B"]
    end

    test "splits backspace characters around escape sequences" do
      parser = InputParser.new()
      {_parser, events} = InputParser.push(parser, "\x08\x1B[A\x08")
      assert events == ["\x08", "\x1B[A", "\x08"]
    end

    test "splits interleaved text and delete characters" do
      parser = InputParser.new()
      {_parser, events} = InputParser.push(parser, "a\x7Fb\x7Fc\x7Fd")
      assert events == ["a", "\x7F", "b", "\x7F", "c", "\x7F", "d"]
    end

    test "does not split pasted carriage return from text" do
      parser = InputParser.new()
      {_parser, events} = InputParser.push(parser, "hello\rworld")
      assert events == ["hello\rworld"]
    end

    test "does not split pasted tab from text" do
      parser = InputParser.new()
      {_parser, events} = InputParser.push(parser, "hello\tworld")
      assert events == ["hello\tworld"]
    end
  end

  describe "multi-chunk assembly" do
    test "assembles CSI sequence from single-byte chunks" do
      parser = InputParser.new()
      {parser, e1} = InputParser.push(parser, "\x1B")
      {parser, e2} = InputParser.push(parser, "[")
      {parser, e3} = InputParser.push(parser, "A")
      assert e1 == []
      assert e2 == []
      assert e3 == ["\x1B[A"]
    end
  end

  describe "bracketed paste" do
    test "emits paste event for bracketed paste sequence" do
      parser = InputParser.new()
      {_parser, events} = InputParser.push(parser, "\x1B[200~hello world\x1B[201~")
      assert events == [%{paste: "hello world"}]
    end

    test "emits paste event for multiline bracketed paste" do
      parser = InputParser.new()
      {_parser, events} = InputParser.push(parser, "\x1B[200~line1\nline2\nline3\x1B[201~")
      assert events == [%{paste: "line1\nline2\nline3"}]
    end

    test "paste content with escape sequences is delivered verbatim" do
      parser = InputParser.new()
      {_parser, events} = InputParser.push(parser, "\x1B[200~\x1B[31mred\x1B[0m\x1B[201~")
      assert events == [%{paste: "\x1B[31mred\x1B[0m"}]
    end

    test "emits normal events before and after bracketed paste" do
      parser = InputParser.new()
      {_parser, events} = InputParser.push(parser, "before\x1B[200~paste\x1B[201~after")
      assert events == ["before", %{paste: "paste"}, "after"]
    end

    test "emits multiple paste events in one chunk" do
      parser = InputParser.new()
      {_parser, events} = InputParser.push(parser, "\x1B[200~a\x1B[201~\x1B[200~b\x1B[201~")
      assert events == [%{paste: "a"}, %{paste: "b"}]
    end

    test "holds incomplete bracketed paste as pending" do
      parser = InputParser.new()
      {parser, events} = InputParser.push(parser, "\x1B[200~hello")
      assert events == []
      assert InputParser.has_pending_escape?(parser) == false
      {parser, events} = InputParser.push(parser, " world\x1B[201~")
      assert events == [%{paste: "hello world"}]
    end

    test "assembles bracketed paste from chunk-by-chunk delivery" do
      parser = InputParser.new()
      {parser, e1} = InputParser.push(parser, "\x1B[2")
      {parser, e2} = InputParser.push(parser, "00~he")
      {parser, e3} = InputParser.push(parser, "llo\x1B[201~")
      assert e1 == []
      assert e2 == []
      assert e3 == [%{paste: "hello"}]
    end

    test "emits empty paste for adjacent paste markers" do
      parser = InputParser.new()
      {_parser, events} = InputParser.push(parser, "\x1B[200~\x1B[201~")
      assert events == [%{paste: ""}]
    end

    test "handles pasteStart split before the tilde" do
      parser = InputParser.new()
      {parser, e1} = InputParser.push(parser, "\x1B[200")
      {parser, e2} = InputParser.push(parser, "~text\x1B[201~")
      assert e1 == []
      assert e2 == [%{paste: "text"}]
    end

    test "hasPendingEscape returns true for length-3 pasteStart prefix" do
      parser = InputParser.new()
      {parser, _events} = InputParser.push(parser, "\x1B[2")
      assert InputParser.has_pending_escape?(parser)
    end

    test "hasPendingEscape returns true for length-4 pasteStart prefix" do
      parser = InputParser.new()
      {parser, _events} = InputParser.push(parser, "\x1B[20")
      assert InputParser.has_pending_escape?(parser)
    end

    test "paste event delivers delete and backspace verbatim without splitting" do
      parser = InputParser.new()
      {_parser, events} = InputParser.push(parser, "\x1B[200~\x7F\x08\x7F\x1B[201~")
      assert events == [%{paste: "\x7F\x08\x7F"}]
    end
  end
end
