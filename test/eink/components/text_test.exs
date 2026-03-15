defmodule Eink.Components.TextTest do
  use ExUnit.Case, async: true

  import Eink.Components

  alias Eink.Dom.Node.{TextNode, DOMElement}

  describe "null/undefined children" do
    test "Text with nil children returns nil" do
      result = text([], nil)
      assert result == nil
    end

    test "Text with empty list returns nil" do
      result = text([], [])
      assert result == nil
    end

    test "Text with only nil children returns nil" do
      result = text([], [nil, nil])
      assert result == nil
    end
  end

  describe "colors" do
    test "text with standard color stores transform" do
      %DOMElement{child_nodes: [%TextNode{node_value: "Hello"}], internal_transform: tf} =
        text([color: "red"], "Hello")

      assert is_function(tf, 2)
      result = tf.("Hello", 0)
      assert result =~ "\e[31m"
      assert result =~ "Hello"
      assert result =~ "\e[39m"
    end

    test "text with dim and bold stores transform" do
      %DOMElement{internal_transform: tf} =
        text([dim_color: true, bold: true], "Hello")

      assert is_function(tf, 2)
      result = tf.("Hello", 0)
      assert result =~ "\e[2m"
      assert result =~ "\e[1m"
      assert result =~ "Hello"
    end

    test "text with hex color stores transform" do
      %DOMElement{internal_transform: tf} =
        text([color: "#ff0000"], "Hello")

      result = tf.("Hello", 0)
      assert result =~ "\e[38;2;255;0;0m"
      assert result =~ "Hello"
    end

    test "text with rgb color stores transform" do
      %DOMElement{internal_transform: tf} =
        text([color: "rgb(255, 0, 0)"], "Hello")

      result = tf.("Hello", 0)
      assert result =~ "\e[38;2;255;0;0m"
    end

    test "text with ansi256 color stores transform" do
      %DOMElement{internal_transform: tf} =
        text([color: "ansi256(196)"], "Hello")

      result = tf.("Hello", 0)
      assert result =~ "\e[38;5;196m"
    end
  end

  describe "background colors" do
    test "text with standard background color stores transform" do
      %DOMElement{internal_transform: tf} =
        text([background_color: "blue"], "Hello")

      result = tf.("Hello", 0)
      assert result =~ "\e[44m"
      assert result =~ "Hello"
      assert result =~ "\e[49m"
    end

    test "text with hex background color stores transform" do
      %DOMElement{internal_transform: tf} =
        text([background_color: "#00ff00"], "Hello")

      result = tf.("Hello", 0)
      assert result =~ "\e[48;2;0;255;0m"
    end

    test "text with rgb background color stores transform" do
      %DOMElement{internal_transform: tf} =
        text([background_color: "rgb(0, 255, 0)"], "Hello")

      result = tf.("Hello", 0)
      assert result =~ "\e[48;2;0;255;0m"
    end

    test "text with ansi256 background color stores transform" do
      %DOMElement{internal_transform: tf} =
        text([background_color: "ansi256(28)"], "Hello")

      result = tf.("Hello", 0)
      assert result =~ "\e[48;5;28m"
    end
  end

  describe "styling" do
    test "text with inversion stores transform" do
      %DOMElement{internal_transform: tf} =
        text([inverse: true], "Hello")

      result = tf.("Hello", 0)
      assert result =~ "\e[7m"
      assert result =~ "Hello"
      assert result =~ "\e[27m"
    end

    test "text with italic stores transform" do
      %DOMElement{internal_transform: tf} =
        text([italic: true], "Hello")

      result = tf.("Hello", 0)
      assert result =~ "\e[3m"
      assert result =~ "\e[23m"
    end

    test "text with underline stores transform" do
      %DOMElement{internal_transform: tf} =
        text([underline: true], "Hello")

      result = tf.("Hello", 0)
      assert result =~ "\e[4m"
      assert result =~ "\e[24m"
    end

    test "text with strikethrough stores transform" do
      %DOMElement{internal_transform: tf} =
        text([strikethrough: true], "Hello")

      result = tf.("Hello", 0)
      assert result =~ "\e[9m"
      assert result =~ "\e[29m"
    end

    test "text with multiple styles stores transform" do
      %DOMElement{internal_transform: tf} =
        text([bold: true, italic: true, underline: true], "Hello")

      result = tf.("Hello", 0)
      assert result =~ "\e[1m"
      assert result =~ "\e[3m"
      assert result =~ "\e[4m"
      assert result =~ "Hello"
    end
  end

  describe "children handling" do
    test "text with string child" do
      %DOMElement{child_nodes: [%TextNode{node_value: "Hello"}]} =
        text([], "Hello")
    end

    test "text with number child" do
      %DOMElement{child_nodes: [%TextNode{node_value: "42"}]} =
        text([], 42)
    end

    test "text with multiple children" do
      %DOMElement{child_nodes: children} =
        text([], ["Hello", " ", "World"])

      assert length(children) == 3
    end

    test "text with nested text component" do
      %DOMElement{node_name: :ink_text, child_nodes: children} =
        text([], [text([color: "blue"], "Blue"), " Text"])

      assert length(children) == 2
    end

    test "text filters empty strings" do
      %DOMElement{child_nodes: [%TextNode{node_value: "Hello"}]} =
        text([], ["", "Hello", ""])
    end
  end

  describe "wrap modes" do
    test "text with wrap mode" do
      %DOMElement{style: %{textWrap: :wrap}} =
        text([wrap: :wrap], "Hello")
    end

    test "text with truncate mode" do
      %DOMElement{style: %{textWrap: :truncate}} =
        text([wrap: :truncate], "Hello")
    end

    test "text with truncate_end mode" do
      %DOMElement{style: %{textWrap: :truncate_end}} =
        text([wrap: :truncate_end], "Hello")
    end

    test "text defaults to wrap mode" do
      %DOMElement{style: %{textWrap: :wrap}} =
        text([], "Hello")
    end
  end

  describe "aria props" do
    test "text with aria-label" do
      %DOMElement{attributes: attrs} =
        text([aria_label: "Accessible text"], "Hello")

      assert Map.get(attrs, "aria-label") == "Accessible text"
    end

    test "text with aria-hidden" do
      %DOMElement{attributes: attrs} =
        text([aria_hidden: true], "Hidden")

      assert Map.get(attrs, "aria-hidden") == true
    end
  end

  describe "transform function" do
    test "text has transform function when styles applied" do
      %DOMElement{internal_transform: transform_fn} =
        text([color: "red"], "Hello")

      assert is_function(transform_fn, 2)

      result = transform_fn.("Hello", 0)
      assert result =~ "Hello"
      assert result =~ "\e[31m"
    end

    test "transform applies styles in correct order" do
      %DOMElement{internal_transform: transform_fn} =
        text([dim_color: true, bold: true, color: "red"], "Test")

      result = transform_fn.("Test", 0)
      assert result =~ "Test"
    end

    test "text without styles has no transform" do
      %DOMElement{internal_transform: nil} =
        text([], "Hello")
    end
  end
end
