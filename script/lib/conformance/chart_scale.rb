# frozen_string_literal: true

require_relative 'count'

module Conformance
  # The value axis of a chart: from zero to a clean number at or above the
  # largest value, in about four clean steps.
  class ChartScale
    STEPS = 4

    def initialize(maximum)
      @maximum = maximum
    end

    def top = step * [(@maximum.to_f / step).ceil, 1].max

    def ticks = (0..top).step(step).to_a

    # In full on an axis under ten thousand (1,500), compact on one that
    # reaches it (2.5K, 1.5M).
    def labels = ticks.map { top < 10_000 ? Conformance.thousands(it) : compact(it) }

    private

    def step
      return 1 if @maximum <= STEPS

      magnitude = 10**(@maximum / STEPS).digits.length.pred
      candidates = [1, 2, 5, 10].map { it * magnitude }
      candidates.insert(2, magnitude * 5 / 2) if magnitude >= 10
      candidates.find { it * STEPS >= @maximum }
    end

    def compact(value)
      return value.to_s if value.zero?

      value >= 1_000_000 ? "#{decimal(value, 1_000_000)}M" : "#{decimal(value, 1_000)}K"
    end

    def decimal(value, unit) = (value % unit).zero? ? (value / unit).to_s : format('%.1f', value.to_f / unit)
  end
end
