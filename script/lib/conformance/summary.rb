# frozen_string_literal: true

require_relative 'count'
require_relative 'result'

module Conformance
  # Every result found in some folders, with totals by area and overall.
  class Summary
    attr_reader :rows

    # Reads every results file under the folders, at any depth.
    def self.load(folders)
      files = folders.flat_map { |folder| Dir.glob('**/*.json', base: folder).map { File.join(folder, it) } }
      new(files.map { Result.read(it) })
    end

    def initialize(results)
      @rows = results.sort_by { [it.package, it.name] }
      duplicate = @rows.map { [it.package, it.name] }.each_cons(2).find { |first, second| first == second }
      return unless duplicate

      package, name = duplicate.first
      raise InvalidResult, "#{package} reports #{name.inspect} twice"
    end

    def areas
      @rows.group_by(&:area).sort.map { |name, results| count(name, results) }
    end

    def total = count('Total', @rows)

    private

    def count(name, results)
      Count.new(name:, passing: results.sum(&:passing), total: results.sum(&:total))
    end
  end
end
