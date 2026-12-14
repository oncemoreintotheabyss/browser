# frozen_string_literal: true

module Conformance
  module Site
    # Upstream tests counted by what happened to them: passing, failing (the
    # expected failures), and not run yet. `known` is false when some result
    # did not say how many tests its suite has, so `not_run` is a lower bound.
    Tally = Data.define(:passing, :failing, :not_run, :known) do
      def self.zero = new(passing: 0, failing: 0, not_run: 0, known: true)

      def self.of(result)
        upstream = result.upstream_total
        new(passing: result.passing, failing: result.total - result.passing,
            not_run: upstream ? upstream - result.total : 0, known: !upstream.nil?)
      end

      def +(other)
        Tally.new(passing: passing + other.passing, failing: failing + other.failing,
                  not_run: not_run + other.not_run, known: known && other.known)
      end

      def upstream = passing + failing + not_run

      # The share of upstream tests passing, exact, for ordering.
      def share = upstream.zero? ? 0 : Rational(passing, upstream)

      def complete? = known && failing.zero? && not_run.zero? && passing.positive?
    end
  end
end
