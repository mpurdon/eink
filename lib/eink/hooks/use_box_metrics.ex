defmodule Eink.Hooks.UseBoxMetrics do
  @moduledoc """
  Hook for measuring a box element's layout metrics.

  Returns the current width, height, and position of a tracked box element.
  Updates automatically when layout changes (terminal resize, content changes).

  ## Returns

  Returns a map with:
  - `:width` - Element width
  - `:height` - Element height
  - `:left` - Distance from left edge of parent
  - `:top` - Distance from top edge of parent
  - `:has_measured` - Whether the element has been measured

  All positions are relative to the element's parent.

  ## Example

      box_ref = ref()
      %{width: width, height: height, has_measured: has_measured} =
        use_box_metrics(box_ref)

      if has_measured do
        # Use measured dimensions
      end
  """

  @type metrics :: %{
          width: non_neg_integer(),
          height: non_neg_integer(),
          left: non_neg_integer(),
          top: non_neg_integer()
        }

  @type result ::
          metrics :: %{
            has_measured: boolean()
          }

  @empty_metrics %{
    width: 0,
    height: 0,
    left: 0,
    top: 0
  }

  @doc """
  Create a box metrics hook specification.
  """
  @spec use_box_metrics(reference()) :: {__MODULE__, reference()}
  def use_box_metrics(box_ref) do
    {__MODULE__, box_ref}
  end

  @doc """
  Get the empty metrics value.
  """
  @spec empty_metrics() :: metrics()
  def empty_metrics, do: @empty_metrics

  @doc """
  Get the default result when no measurements are available.
  """
  @spec default_result() :: result()
  def default_result do
    Map.put(@empty_metrics, :has_measured, false)
  end
end
