# frozen_string_literal: true

require 'json'
require_relative 'history'

module Conformance
  # The committed data behind the report, project/conformance.json: the
  # history of the overall counts, and every result in the shape packages
  # write them. It is what a public page would read.
  class DataFile
    attr_reader :path

    def initialize(path)
      @path = path
    end

    def history
      return History.new([]) unless File.exist?(@path)

      History.from_data(JSON.parse(File.read(@path)).fetch('history'))
    end

    def generate(history:, summary:)
      data = { 'history' => history.to_data, 'results' => summary.results.map(&:to_data) }
      "#{JSON.pretty_generate(data)}\n"
    end
  end
end
