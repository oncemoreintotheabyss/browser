# frozen_string_literal: true

require 'cgi'
require_relative 'chart_scale'
require_relative 'chart_style'
require_relative 'count'

module Conformance
  # An SVG line chart of how many tests pass at each snapshot, for one area or
  # in total, from zero up. Snapshots are spaced evenly, not by time: the
  # report is regenerated irregularly, sometimes several times a day.
  class LineChart
    WIDTH = 640
    HEIGHT = 200
    LEFT = 56
    RIGHT = 512
    TOP = 60
    BOTTOM = 172

    # Points are [date, count] for every snapshot, oldest first; the count is
    # nil for a snapshot from before the area had results.
    def initialize(title:, points:)
      @title = title
      @points = points
      @plotted = points.each_index.select { points[it].last }
      @scale = ChartScale.new(@plotted.map { points[it].last.passing }.max || 0)
    end

    def to_s
      [
        %(<svg xmlns="http://www.w3.org/2000/svg" width="#{WIDTH}" height="#{HEIGHT}" ) +
          %(viewBox="0 0 #{WIDTH} #{HEIGHT}" role="img" aria-label="#{escape(description)}">),
        "<title>#{escape(description)}</title>",
        "<style>\n#{CHART_STYLE}</style>",
        %(<rect class="surface" x="0.5" y="0.5" width="#{WIDTH - 1}" height="#{HEIGHT - 1}" rx="8"/>),
        *heading, *grid, *series, *end_label, *dates,
        "</svg>\n"
      ].join("\n")
    end

    private

    def latest = @points[@plotted.last].last

    def description
      return "#{@title}: no results yet" if @plotted.empty?

      date = @points[@plotted.last].first
      "#{@title}: #{Conformance.thousands(latest.passing)} of #{Conformance.thousands(latest.total)} tests pass " \
        "(#{latest.percent}) on #{date}"
    end

    def heading
      [
        %(<text class="title" x="16" y="24">#{escape(@title)}</text>),
        %(<text x="16" y="40">Tests passing</text>)
      ]
    end

    def grid
      @scale.ticks.zip(@scale.labels).flat_map do |tick, label|
        y = y(tick)
        [
          %(<line class="grid" x1="#{LEFT}" y1="#{y}" x2="#{RIGHT}" y2="#{y}"/>),
          %(<text x="#{LEFT - 8}" y="#{y + 4}" text-anchor="end">#{label}</text>)
        ]
      end
    end

    def series
      return [] if @plotted.empty?

      line = @plotted.map { "#{x(it)},#{y(@points[it].last.passing)}" }.join(' ')
      wash = "#{x(@plotted.first)},#{BOTTOM} #{line} #{latest_x},#{BOTTOM}"
      [
        (%(<polygon class="wash" points="#{wash}"/>) if @plotted.length > 1),
        %(<polyline class="line" points="#{line}"/>),
        %(<circle class="dot" cx="#{latest_x}" cy="#{latest_y}" r="4"/>)
      ].compact
    end

    def latest_x = x(@plotted.last)

    def latest_y = y(latest.passing)

    def end_label
      return [] if @plotted.empty?

      x = latest_x + 10
      y = latest_y + 4
      [
        %(<text class="value" x="#{x}" y="#{y}">#{Conformance.thousands(latest.passing)}</text>),
        %(<text x="#{x}" y="#{y + 16}">#{latest.percent} of #{Conformance.thousands(latest.total)}</text>)
      ]
    end

    def dates
      return [] if @plotted.empty?

      first, last = @plotted.values_at(0, -1)
      return [date(first, anchor: 'middle')] if first == last

      [date(first, anchor: 'start'), date(last, anchor: 'end')]
    end

    def date(index, anchor:)
      %(<text x="#{x(index)}" y="#{BOTTOM + 20}" text-anchor="#{anchor}">#{@points[index].first}</text>)
    end

    def x(index)
      return (LEFT + RIGHT) / 2 if @points.length == 1

      (LEFT + (index * (RIGHT - LEFT).to_f / (@points.length - 1))).round(1)
    end

    def y(value) = (BOTTOM - (value * (BOTTOM - TOP).to_f / @scale.top)).round(1)

    def escape(text) = CGI.escapeHTML(text)
  end
end
