# frozen_string_literal: true

module Conformance
  # The share of tests that pass as a bar of Unicode block characters, for a
  # Markdown table: full blocks, one partial block in eighths, then light shade
  # for what is left. Rounded down, so the bar is full only when every test passes.
  class ProgressBar
    EIGHTHS = ['', '▏', '▎', '▍', '▌', '▋', '▊', '▉'].freeze
    FULL = '█'
    EMPTY = '░'

    def initialize(count, width: 20)
      @count = count
      @width = width
    end

    def to_s
      eighths = @count.passing * @width * 8 / @count.total
      full, partial = eighths.divmod(8)
      drawn = (FULL * full) + EIGHTHS[partial]
      drawn + (EMPTY * (@width - full - (partial.zero? ? 0 : 1)))
    end
  end
end
