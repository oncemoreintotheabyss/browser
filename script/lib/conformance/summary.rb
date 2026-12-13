# frozen_string_literal: true

require_relative 'count'
require_relative 'coverage'
require_relative 'result'

module Conformance
  # Every result found in some folders, the report's rows, and totals by area
  # and overall.
  class Summary
    attr_reader :results

    # Reads every results file under the folders, at any depth.
    def self.load(folders)
      files = folders.flat_map { |folder| Dir.glob('**/*.json', base: folder).map { File.join(folder, it) } }
      new(files.map { Result.read(it) })
    end

    # Reads the results back from the committed data file,
    # project/conformance.json.
    def self.read(data_file)
      fields = JSON.parse(File.read(data_file)).fetch('results')
      new(fields.map { Result.parse(it, source: data_file) })
    end

    def initialize(results)
      @results = results.sort_by { [it.package, it.name, it.path] }
      duplicate = @results.map { [it.package, it.name, it.path] }.each_cons(2).find { |first, second| first == second }
      return unless duplicate

      package, name, path = duplicate.first
      raise InvalidResult, "#{package} reports #{name.inspect} for #{path} twice"
    end

    # One row per package and name: a package may report a suite file by file
    # under one name, and the row adds them up under the path they share.
    def rows
      @results.chunk_while { |first, second| [first.package, first.name] == [second.package, second.name] }
              .map { row(it) }
    end

    def areas
      @results.group_by(&:area).sort.map { |name, results| count(name, results) }
    end

    def total = count('Total', @results)

    # Each area against the upstream totals of its results.
    def area_coverage
      @results.group_by(&:area).sort.map { |name, results| coverage(name, results) }
    end

    def total_coverage = coverage('Total', @results)

    # One row of the report against its upstream total.
    def row_coverage(row) = coverage(row.name, [row])

    private

    def row(results)
      results.first.with(
        errata:            results.sum(&:errata),
        errors:            results.sum(&:errors),
        expected_failures: results.sum(&:expected_failures),
        skip_reasons:      skip_reasons(results),
        skipped:           results.sum(&:skipped),
        passing:           results.sum(&:passing),
        path:              common_path(results.map(&:path)),
        revision:          results.map(&:revision).uniq.join(' '),
        total:             results.sum(&:total),
        upstream_total:    upstream_total(results)
      )
    end

    # How many tests of the row each reason skipped.
    def skip_reasons(results)
      results.map(&:skip_reasons).reduce { |sum, reasons| sum.merge(reasons) { |_reason, first, second| first + second } }
    end

    def upstream_total(results)
      totals = results.map(&:upstream_total)
      totals.all? ? totals.sum : nil
    end

    def coverage(name, results)
      Coverage.new(name:, passing: results.sum(&:passing), upstream: results.sum { it.upstream_total || it.total },
                   known: results.all?(&:upstream_total))
    end

    def common_path(paths)
      folders = paths.map { it.split('/') }
      shared = folders.first.take_while.with_index { |folder, index| folders.all? { it[index] == folder } }
      shared.join('/')
    end

    def count(name, results)
      Count.new(name:, passing: results.sum(&:passing), total: results.sum(&:total))
    end
  end
end
