# frozen_string_literal: true

require_relative 'javascript_scanner'

# The patterns a test file expects to be a SyntaxError: the regular
# expression literal of a negative parse test, and each
# `new RegExp("...", "...")` with string literal arguments inside
# `assert.throws(SyntaxError, ...)`.
class SyntaxErrorCases
  def initialize(file:, text:)
    @file = file
    @text = text
    @scanner = JavaScriptScanner.new(text)
  end

  def cases
    negative_literal_cases + constructor_cases
  end

  private

  def negative_literal_cases
    return [] unless @text.match?(/negative:\s*\n\s*phase: parse/)

    start = @text.index('$DONOTEVALUATE()')
    slash = start && @text.index(%r{^\s*/}, start)
    body, flags, = slash && @scanner.regular_expression_literal(@text.index('/', slash))
    return [] if body.nil?

    [{ file: @file, pattern: body, flags:, syntaxError: true }]
  end

  def constructor_cases
    segments = @text.split('assert.throws(SyntaxError').drop(1).map { it.split(/\bassert\b/).first }
    segments.filter_map { constructor_case(it) }
  end

  def constructor_case(segment)
    scanner = JavaScriptScanner.new(segment)
    start = segment.index(/new RegExp\(|\bRegExp\(/)
    return if start.nil?

    pattern, position = scanner.string_literal(segment.index('(', start) + 1)
    return if pattern.nil?

    flags, position = flags_argument(scanner, segment, position)
    return if position.nil? || segment[scanner.skip_space(position)] != ')'

    { file: @file, patternString: pattern, flagsString: flags, syntaxError: true }
  end

  def flags_argument(scanner, segment, position)
    after = scanner.skip_space(position)
    return ['', after] unless segment[after] == ','

    scanner.string_literal(after + 1)
  end
end
