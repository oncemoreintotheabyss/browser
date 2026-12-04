# frozen_string_literal: true

require_relative 'javascript_scanner'

# The matches a test file checks with a regular expression literal and a
# string literal: `/re/.exec("...")` or `/re/.test("...")`, in one of the
# shapes test262 writes them.
#
#   var __executed = /re/.exec("..."); var __expected = [...]; __expected.index = n;
#   var __executed = /re/.test("..."); assert(!__executed, ...);
#   assert(/re/.test("...")) and assert(!/re/.test("..."))
#   assert.sameValue(/re/.test("..."), true or false)
#   assert.sameValue(/re/.exec("..."), null)
#   assert.compareArray(/re/.exec("..."), [...])
#
# Anything else is skipped and listed with --skipped.
class MatchCases
  attr_reader :skipped

  def initialize(file:, text:)
    @file = file
    @text = text
    @scanner = JavaScriptScanner.new(text)
    @skipped = []
  end

  def cases
    calls.filter_map do |call|
      expectation = expectation_for(call)
      @skipped << "#{@file}: #{@text[call[:start], 80].lines.first.strip}" if expectation.nil?
      expectation && { file: @file, pattern: call[:body], flags: call[:flags], input: call[:input] }
        .merge(expectation)
    end
  end

  private

  # Every `/re/flags.method("...")` where a regular expression may start.
  def calls
    found = []
    @text.each_char.with_index do |character, index|
      next unless character == '/' && regular_expression_may_start?(index)

      call = call_at(index)
      found << call if call
    end
    found
  end

  def regular_expression_may_start?(index)
    before = @text[0...index].rstrip
    !before.empty? && '=(!,'.include?(before[-1])
  end

  def call_at(start)
    body, flags, position = @scanner.regular_expression_literal(start)
    return if body.nil?

    method = @text[position..][/\A\.(exec|test)\(/, 1]
    return if method.nil?

    input, after = @scanner.string_literal(position + method.length + 2)
    return if input.nil? || @text[@scanner.skip_space(after)] != ')'

    { start:, body:, flags:, method:, input:, after: @scanner.skip_space(after) + 1 }
  end

  def expectation_for(call)
    before = @text[0...call[:start]].rstrip
    return executed_expectation(call) if before.end_with?('__executed =')
    return asserted_expectation(before, call) if before.end_with?('assert(', 'assert(!')
    return same_value_expectation(call) if before.end_with?('assert.sameValue(')

    compared_array_expectation(call) if before.end_with?('assert.compareArray(')
  end

  def asserted_expectation(before, call)
    call[:method] == 'test' ? { matches: !before.end_with?('!') } : nil
  end

  def same_value_expectation(call)
    value = @text[call[:after]..][/\A\s*,\s*(true|false|null)\b/, 1]
    return { matches: value == 'true' } if call[:method] == 'test' && %w[true false].include?(value)

    { matches: false } if call[:method] == 'exec' && value == 'null'
  end

  def compared_array_expectation(call)
    comma = @text[call[:after]..][/\A\s*,/]
    return unless call[:method] == 'exec' && comma

    captures, = @scanner.array_of_strings(call[:after] + comma.length)
    captures && { matches: true, captures: }
  end

  # The file's `__expected` for an exec, or its assertion on `__executed`
  # for a test. Only for files that assign `__executed` once.
  def executed_expectation(call)
    return if @text.scan('__executed =').length != 1

    call[:method] == 'exec' ? expected_array : asserted_boolean
  end

  def expected_array
    start = @text.index(/__expected = \[/)
    return if start.nil?

    captures, = @scanner.array_of_strings(@text.index('[', start))
    index = @text[/__expected\.index = (\d+);/, 1]
    captures && index && { matches: true, captures:, index: Integer(index) }
  end

  def asserted_boolean
    return { matches: false } if @text.match?(/assert\(\s*!__executed\b/)
    return { matches: true } if @text.match?(/assert\(\s*__executed\b/)

    value = @text[/assert\.sameValue\(\s*__executed\s*,\s*(true|false)\b/, 1]
    value && { matches: value == 'true' }
  end
end
