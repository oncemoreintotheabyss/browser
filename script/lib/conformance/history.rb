# frozen_string_literal: true

require_relative 'count'

module Conformance
  # The overall counts at one update of the report.
  HistoryEntry = Data.define(:commit, :date, :passing, :total) do
    include Percent
  end

  # The overall counts at every update of the report, newest first.
  History = Data.define(:entries) do
    def self.from_data(data)
      new(data.map { HistoryEntry.new(**it.transform_keys(&:to_sym)) })
    end

    # A rerun for the same commit replaces that commit's entry instead of adding one.
    def record(commit:, count:, date:)
      entry = HistoryEntry.new(commit:, date:, passing: count.passing, total: count.total)
      older = entries.first&.commit == commit ? entries.drop(1) : entries

      History.new([entry, *older])
    end

    def to_data = entries.map { it.to_h.transform_keys(&:to_s) }
  end
end
