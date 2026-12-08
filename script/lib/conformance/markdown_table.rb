# frozen_string_literal: true

module Conformance
  # A Markdown table. Text columns are aligned left and number columns right,
  # and every column is padded to its widest cell so the table lines up in
  # plain text too.
  class MarkdownTable
    def initialize(header, rows, numbers:)
      @lines = [header, *rows]
      @numbers = numbers
    end

    def to_s
      lines = @lines.map { pad(it) }
      alignments = widths.each_with_index.map { |width, index| separator(width, index) }
      [lines.first, alignments, *lines.drop(1)].map { "| #{it.join(' | ')} |\n" }.join
    end

    private

    def widths = @lines.first.each_index.map { |index| @lines.map { it[index].length }.max }

    def separator(width, index) = @numbers.include?(index) ? "#{'-' * (width - 1)}:" : ":#{'-' * (width - 1)}"

    def pad(cells)
      cells.each_with_index.map do |cell, index|
        @numbers.include?(index) ? cell.rjust(widths[index]) : cell.ljust(widths[index])
      end
    end
  end
end
