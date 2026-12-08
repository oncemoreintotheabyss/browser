# frozen_string_literal: true

require_relative 'line_chart'

module Conformance
  # The report's charts, project/conformance/charts: one in total and one per
  # area, drawn from the history.
  class ChartSet
    TOTAL = 'total.svg'

    def self.file_name(area) = "#{area.downcase.gsub(/[^a-z0-9]+/, '-')}.svg"

    # The snapshots are oldest first, as HistoryFolder reads them.
    def initialize(snapshots)
      @snapshots = snapshots
    end

    # Chart files by name: the total first, then the areas by name.
    def files
      areas = @snapshots.flat_map { it.areas.map(&:name) }.uniq.sort
      charts = { TOTAL => LineChart.new(title: 'Total', points: @snapshots.map { [it.date, it.total] }) }
      areas.each { charts[ChartSet.file_name(it)] = LineChart.new(title: it, points: points(it)) }
      charts.transform_values(&:to_s)
    end

    private

    def points(area) = @snapshots.map { |snapshot| [snapshot.date, snapshot.areas.find { it.name == area }] }
  end
end
