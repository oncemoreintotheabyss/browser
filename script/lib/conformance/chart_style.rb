# frozen_string_literal: true

module Conformance
  # The style sheet inside every conformance chart: its own surface, text, and
  # series colors, light and dark, so it reads on either GitHub theme. One
  # series, so one hue: categorical slot 1 of the dataviz reference palette.
  CHART_STYLE = <<~CSS
    text { font: 12px -apple-system, BlinkMacSystemFont, "Segoe UI", Helvetica, Arial, sans-serif; fill: #666666; }
    .surface { fill: #ffffff; stroke: rgba(11, 11, 11, 0.1); }
    .title, .value { fill: #191919; }
    .title { font-size: 14px; font-weight: 600; }
    .grid { stroke: #e7e7e7; stroke-width: 1; }
    .line { fill: none; stroke: #257de0; stroke-width: 2; stroke-linejoin: round; stroke-linecap: round; }
    .wash { fill: #257de0; fill-opacity: 0.1; }
    .dot { fill: #257de0; stroke: #ffffff; stroke-width: 2; }
    @media (prefers-color-scheme: dark) {
      text { fill: #9c9c9c; }
      .surface { fill: #191919; stroke: rgba(255, 255, 255, 0.1); }
      .title, .value { fill: #efefef; }
      .grid { stroke: #303030; }
      .line { stroke: #338ced; }
      .wash { fill: #338ced; }
      .dot { fill: #338ced; stroke: #191919; }
    }
  CSS
end
