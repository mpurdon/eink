defmodule Eink.Styles do
  @moduledoc """
  Styles configuration for Box components.

  Provides a struct and functions for managing CSS-like styles including:
  - Position styles (position, top, right, bottom, left)
  - Margin styles (margin, marginX, marginY, marginTop/Bottom/Left/Right)
  - Padding styles (padding, paddingX, paddingY, paddingTop/Bottom/Left/Right)
  - Flex styles (flexGrow, flexShrink, flexDirection, flexBasis, flexWrap, alignItems, alignSelf, alignContent, justifyContent)
  - Dimension styles (width, height, minWidth, minHeight, maxWidth, maxHeight, aspectRatio)
  - Gap styles (gap, columnGap, rowGap)
  - Display styles (display)
  - Border styles (borderStyle, borderTop/Bottom/Left/Right, borderColor)
  - Overflow styles (overflow, overflowX, overflowY)
  - Background color (backgroundColor)
  - Text wrap (textWrap)

  Based on Ink's styles.ts
  """

  @type text_wrap ::
          :wrap
          | :end
          | :middle
          | :truncate_end
          | :truncate
          | :truncate_middle
          | :truncate_start

  @type position :: :absolute | :relative | :static

  @type flex_direction :: :row | :column | :row_reverse | :column_reverse

  @type flex_wrap :: :nowrap | :wrap | :wrap_reverse

  @type align_items :: :flex_start | :center | :flex_end | :stretch | :baseline

  @type align_self :: :flex_start | :center | :flex_end | :auto | :stretch | :baseline

  @type align_content ::
          :flex_start
          | :flex_end
          | :center
          | :stretch
          | :space_between
          | :space_around
          | :space_evenly

  @type justify_content ::
          :flex_start
          | :flex_end
          | :space_between
          | :space_around
          | :space_evenly
          | :center

  @type display :: :flex | :none

  @type overflow :: :visible | :hidden

  @type custom_border :: %{
          top_left: String.t(),
          top: String.t(),
          top_right: String.t(),
          left: String.t(),
          right: String.t(),
          bottom_left: String.t(),
          bottom: String.t(),
          bottom_right: String.t()
        }

  @type border_style ::
          :single
          | :double
          | :round
          | :bold
          | :single_double
          | :double_single
          | :classic
          | :none
          | custom_border()

  @type dimension :: number() | String.t() | nil

  @type t :: %__MODULE__{
          textWrap: text_wrap() | nil,
          position: position() | nil,
          top: dimension(),
          right: dimension(),
          bottom: dimension(),
          left: dimension(),
          columnGap: number() | nil,
          rowGap: number() | nil,
          gap: number() | nil,
          margin: number() | nil,
          marginX: number() | nil,
          marginY: number() | nil,
          marginTop: number() | nil,
          marginBottom: number() | nil,
          marginLeft: number() | nil,
          marginRight: number() | nil,
          padding: number() | nil,
          paddingX: number() | nil,
          paddingY: number() | nil,
          paddingTop: number() | nil,
          paddingBottom: number() | nil,
          paddingLeft: number() | nil,
          paddingRight: number() | nil,
          flexGrow: number() | nil,
          flexShrink: number() | nil,
          flexDirection: flex_direction() | nil,
          flexBasis: dimension(),
          flexWrap: flex_wrap() | nil,
          alignItems: align_items() | nil,
          alignSelf: align_self() | nil,
          alignContent: align_content() | nil,
          justifyContent: justify_content() | nil,
          width: dimension(),
          height: dimension(),
          minWidth: dimension(),
          minHeight: dimension(),
          maxWidth: dimension(),
          maxHeight: dimension(),
          aspectRatio: number() | nil,
          display: display() | nil,
          borderStyle: border_style() | nil,
          borderTop: boolean() | nil,
          borderBottom: boolean() | nil,
          borderLeft: boolean() | nil,
          borderRight: boolean() | nil,
          borderColor: String.t() | nil,
          borderTopColor: String.t() | nil,
          borderBottomColor: String.t() | nil,
          borderLeftColor: String.t() | nil,
          borderRightColor: String.t() | nil,
          borderDimColor: boolean() | nil,
          borderTopDimColor: boolean() | nil,
          borderBottomDimColor: boolean() | nil,
          borderLeftDimColor: boolean() | nil,
          borderRightDimColor: boolean() | nil,
          overflow: overflow() | nil,
          overflowX: overflow() | nil,
          overflowY: overflow() | nil,
          backgroundColor: String.t() | nil
        }

  defstruct textWrap: nil,
            position: nil,
            top: nil,
            right: nil,
            bottom: nil,
            left: nil,
            columnGap: nil,
            rowGap: nil,
            gap: nil,
            margin: nil,
            marginX: nil,
            marginY: nil,
            marginTop: nil,
            marginBottom: nil,
            marginLeft: nil,
            marginRight: nil,
            padding: nil,
            paddingX: nil,
            paddingY: nil,
            paddingTop: nil,
            paddingBottom: nil,
            paddingLeft: nil,
            paddingRight: nil,
            flexGrow: nil,
            flexShrink: nil,
            flexDirection: nil,
            flexBasis: nil,
            flexWrap: nil,
            alignItems: nil,
            alignSelf: nil,
            alignContent: nil,
            justifyContent: nil,
            width: nil,
            height: nil,
            minWidth: nil,
            minHeight: nil,
            maxWidth: nil,
            maxHeight: nil,
            aspectRatio: nil,
            display: nil,
            borderStyle: nil,
            borderTop: nil,
            borderBottom: nil,
            borderLeft: nil,
            borderRight: nil,
            borderColor: nil,
            borderTopColor: nil,
            borderBottomColor: nil,
            borderLeftColor: nil,
            borderRightColor: nil,
            borderDimColor: nil,
            borderTopDimColor: nil,
            borderBottomDimColor: nil,
            borderLeftDimColor: nil,
            borderRightDimColor: nil,
            overflow: nil,
            overflowX: nil,
            overflowY: nil,
            backgroundColor: nil

  @spec new() :: t()
  def new, do: %__MODULE__{}

  @spec new(map() | keyword()) :: t()
  def new(attrs) when is_list(attrs) do
    struct(__MODULE__, attrs)
  end

  def new(attrs) when is_map(attrs) do
    struct(__MODULE__, Map.to_list(attrs))
  end

  @spec merge(t(), t() | map()) :: t()
  def merge(%__MODULE__{} = existing, %__MODULE__{} = new_style) do
    Map.merge(existing, new_style, fn
      _key, nil, new_val -> new_val
      _key, existing_val, nil -> existing_val
      _key, _existing_val, new_val -> new_val
    end)
  end

  def merge(%__MODULE__{} = existing, new_attrs) when is_map(new_attrs) do
    Map.merge(existing, new_attrs, fn
      _key, nil, new_val -> new_val
      _key, existing_val, nil -> existing_val
      _key, _existing_val, new_val -> new_val
    end)
  end

  @spec has_border?(t()) :: boolean()
  def has_border?(%__MODULE__{borderStyle: nil}), do: false
  def has_border?(%__MODULE__{borderStyle: :none}), do: false
  def has_border?(%__MODULE__{}), do: true

  @spec get_border_widths(t()) :: %{
          top: non_neg_integer(),
          right: non_neg_integer(),
          bottom: non_neg_integer(),
          left: non_neg_integer()
        }
  def get_border_widths(%__MODULE__{borderStyle: nil}) do
    %{top: 0, right: 0, bottom: 0, left: 0}
  end

  def get_border_widths(%__MODULE__{borderStyle: :none}) do
    %{top: 0, right: 0, bottom: 0, left: 0}
  end

  def get_border_widths(%__MODULE__{} = styles) do
    %{
      top: if(styles.borderTop == false, do: 0, else: 1),
      bottom: if(styles.borderBottom == false, do: 0, else: 1),
      left: if(styles.borderLeft == false, do: 0, else: 1),
      right: if(styles.borderRight == false, do: 0, else: 1)
    }
  end

  @spec hidden?(t()) :: boolean()
  def hidden?(%__MODULE__{display: :none}), do: true
  def hidden?(_), do: false

  @spec get_margin(t()) :: %{
          top: number() | nil,
          right: number() | nil,
          bottom: number() | nil,
          left: number() | nil
        }
  def get_margin(%__MODULE__{} = styles) do
    %{
      top: styles.marginTop || styles.marginY || styles.margin,
      right: styles.marginRight || styles.marginX || styles.margin,
      bottom: styles.marginBottom || styles.marginY || styles.margin,
      left: styles.marginLeft || styles.marginX || styles.margin
    }
  end

  @spec get_padding(t()) :: %{
          top: number() | nil,
          right: number() | nil,
          bottom: number() | nil,
          left: number() | nil
        }
  def get_padding(%__MODULE__{} = styles) do
    %{
      top: styles.paddingTop || styles.paddingY || styles.padding,
      right: styles.paddingRight || styles.paddingX || styles.padding,
      bottom: styles.paddingBottom || styles.paddingY || styles.padding,
      left: styles.paddingLeft || styles.paddingX || styles.padding
    }
  end

  @spec parse_dimension(dimension()) :: {:point, number()} | {:percent, number()} | nil
  def parse_dimension(nil), do: nil
  def parse_dimension(value) when is_number(value), do: {:point, value}

  def parse_dimension(value) when is_binary(value) do
    trimmed = String.trim(value)

    if String.ends_with?(trimmed, "%") do
      percent_str = String.trim_trailing(trimmed, "%")

      case Float.parse(percent_str) do
        {num, _} -> {:percent, num}
        :error -> nil
      end
    else
      case Integer.parse(trimmed) do
        {num, ""} -> {:point, num}
        _ -> nil
      end
    end
  end

  def parse_dimension(_), do: nil

  @spec flex_direction_to_yoga(flex_direction() | nil) :: atom()
  def flex_direction_to_yoga(nil), do: :row
  def flex_direction_to_yoga(:row), do: :row
  def flex_direction_to_yoga(:column), do: :column
  def flex_direction_to_yoga(:row_reverse), do: :row_reverse
  def flex_direction_to_yoga(:column_reverse), do: :column_reverse

  @spec flex_wrap_to_yoga(flex_wrap() | nil) :: atom()
  def flex_wrap_to_yoga(nil), do: :no_wrap
  def flex_wrap_to_yoga(:nowrap), do: :no_wrap
  def flex_wrap_to_yoga(:wrap), do: :wrap
  def flex_wrap_to_yoga(:wrap_reverse), do: :wrap_reverse

  @spec align_items_to_yoga(align_items() | nil) :: atom()
  def align_items_to_yoga(nil), do: :stretch
  def align_items_to_yoga(:stretch), do: :stretch
  def align_items_to_yoga(:flex_start), do: :flex_start
  def align_items_to_yoga(:center), do: :center
  def align_items_to_yoga(:flex_end), do: :flex_end
  def align_items_to_yoga(:baseline), do: :baseline

  @spec align_self_to_yoga(align_self() | nil) :: atom()
  def align_self_to_yoga(nil), do: :auto
  def align_self_to_yoga(:auto), do: :auto
  def align_self_to_yoga(:flex_start), do: :flex_start
  def align_self_to_yoga(:center), do: :center
  def align_self_to_yoga(:flex_end), do: :flex_end
  def align_self_to_yoga(:stretch), do: :stretch
  def align_self_to_yoga(:baseline), do: :baseline

  @spec align_content_to_yoga(align_content() | nil) :: atom()
  def align_content_to_yoga(nil), do: :flex_start
  def align_content_to_yoga(:flex_start), do: :flex_start
  def align_content_to_yoga(:center), do: :center
  def align_content_to_yoga(:flex_end), do: :flex_end
  def align_content_to_yoga(:stretch), do: :stretch
  def align_content_to_yoga(:space_between), do: :space_between
  def align_content_to_yoga(:space_around), do: :space_around
  def align_content_to_yoga(:space_evenly), do: :space_evenly

  @spec justify_content_to_yoga(justify_content() | nil) :: atom()
  def justify_content_to_yoga(nil), do: :flex_start
  def justify_content_to_yoga(:flex_start), do: :flex_start
  def justify_content_to_yoga(:center), do: :center
  def justify_content_to_yoga(:flex_end), do: :flex_end
  def justify_content_to_yoga(:space_between), do: :space_between
  def justify_content_to_yoga(:space_around), do: :space_around
  def justify_content_to_yoga(:space_evenly), do: :space_evenly

  @spec position_to_yoga(position() | nil) :: atom()
  def position_to_yoga(nil), do: :relative
  def position_to_yoga(:relative), do: :relative
  def position_to_yoga(:absolute), do: :absolute
  def position_to_yoga(:static), do: :static

  @spec total_horizontal_padding(t()) :: non_neg_integer()
  def total_horizontal_padding(%__MODULE__{} = styles) do
    left = styles.paddingLeft || styles.paddingX || styles.padding || 0
    right = styles.paddingRight || styles.paddingX || styles.padding || 0
    left + right
  end

  @spec total_vertical_padding(t()) :: non_neg_integer()
  def total_vertical_padding(%__MODULE__{} = styles) do
    top = styles.paddingTop || styles.paddingY || styles.padding || 0
    bottom = styles.paddingBottom || styles.paddingY || styles.padding || 0
    top + bottom
  end

  @spec total_horizontal_margin(t()) :: non_neg_integer()
  def total_horizontal_margin(%__MODULE__{} = styles) do
    left = styles.marginLeft || styles.marginX || styles.margin || 0
    right = styles.marginRight || styles.marginX || styles.margin || 0
    left + right
  end

  @spec total_vertical_margin(t()) :: non_neg_integer()
  def total_vertical_margin(%__MODULE__{} = styles) do
    top = styles.marginTop || styles.marginY || styles.margin || 0
    bottom = styles.marginBottom || styles.marginY || styles.margin || 0
    top + bottom
  end
end
