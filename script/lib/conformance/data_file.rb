# frozen_string_literal: true

require 'json'

module Conformance
  # The committed data behind the report, project/conformance.json: every
  # result in the shape packages write them. It is what a public page would
  # read. The history is in project/conformance/history.
  class DataFile
    def initialize(summary)
      @summary = summary
    end

    def to_s = "#{JSON.pretty_generate({ 'results' => @summary.results.map(&:to_data) })}\n"
  end
end
