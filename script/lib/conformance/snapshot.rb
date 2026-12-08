# frozen_string_literal: true

require 'json'
require_relative 'count'

module Conformance
  # The counts by area at one update of the report, one file per update in
  # project/conformance/history, so that two branches never edit the same file.
  Snapshot = Data.define(:areas, :commit, :time) do
    def self.from_data(data)
      areas = data.fetch('areas').map { Count.new(**it.transform_keys(&:to_sym)) }
      new(areas:, commit: data.fetch('commit'), time: data.fetch('time'))
    end

    # Taken from a summary, at a UTC time written like 2026-12-03T12:00:00Z.
    def self.take(commit:, summary:, time:) = new(areas: summary.areas, commit:, time:)

    def total = Count.new(name: 'Total', passing: areas.sum(&:passing), total: areas.sum(&:total))

    def date = time[0, 10]

    # Sorting the file names sorts the snapshots by time.
    def file_name = "#{time.delete('-:')}-#{commit}.json"

    def generate
      data = { 'areas' => areas.map { it.to_h.transform_keys(&:to_s) }, 'commit' => commit, 'time' => time }
      "#{JSON.pretty_generate(data)}\n"
    end
  end
end
