# frozen_string_literal: true

require_relative 'count'

module Conformance
  # How many tests pass out of every test the upstream suite has for a spec,
  # whether or not they ran. A result that does not say how many its suite has
  # counts only what ran, so the upstream total is then a lower bound (`known`
  # is false) and the row can never be complete.
  Coverage = Data.define(:name, :passing, :upstream, :known) do
    include Percent

    # Percent divides by `total`: here, the upstream total.
    def total = upstream

    def complete? = known && passing == upstream

    def to_go = upstream - passing

    def upstream_label = known ? Conformance.thousands(upstream) : "≥ #{Conformance.thousands(upstream)}"

    def status
      return '✅' if complete?
      return "#{Conformance.thousands(to_go)} to go" if known

      'subset'
    end
  end
end
