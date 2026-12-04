# frozen_string_literal: true

require_relative 'count'

module Conformance
  # A summary as plain text for the terminal: one row per result, then the
  # totals by area and overall.
  class TextTable
    def initialize(summary)
      @summary = summary
    end

    def to_s
      results = @summary.rows.map { [it.package, it.name, *numbers(it)] }
      counts = [*@summary.areas, @summary.total].map { [it.name, *numbers(it)] }

      "#{columns(%w[Package Suite Passing Total Percent], results, text_columns: 2)}\n" \
        "#{columns(%w[Area Passing Total Percent], counts, text_columns: 1)}"
    end

    private

    def numbers(count) = [Conformance.thousands(count.passing), Conformance.thousands(count.total), count.percent]

    # Text columns are aligned left and number columns right.
    def columns(header, rows, text_columns:)
      lines = [header, *rows]
      widths = header.each_index.map { |index| lines.map { it[index].length }.max }
      lines.map { "#{align(it, widths:, text_columns:).join('  ')}\n" }.join
    end

    def align(cells, widths:, text_columns:)
      cells.each_with_index.map do |cell, index|
        index < text_columns ? cell.ljust(widths[index]) : cell.rjust(widths[index])
      end
    end
  end
end
