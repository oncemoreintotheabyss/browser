# frozen_string_literal: true

require_relative 'call_scanner'

# The pairs of expressions a test262 file asserts to be the same value, as
# source text: [actual, expected]. Two spellings are understood:
#
#     assert.sameValue(actual, expected, 'message');
#     if (actual !== expected) {
class AssertedPairs
  GUARD_OPENING = 'if ('
  GUARD_CLOSING = ') {'
  GUARD_OPERATOR = ' !== '

  def initialize(source)
    @source = source
  end

  def pairs
    asserted_pairs + guarded_pairs
  end

  private

  def asserted_pairs
    calls = CallScanner.new(source: @source, callee: 'assert.sameValue').calls

    calls.select { it.length >= 2 }.map { it.first(2) }
  end

  def guarded_pairs
    lines = @source.lines.map(&:strip)
    guards = lines.select { it.start_with?(GUARD_OPENING) && it.end_with?(GUARD_CLOSING) }
    conditions = guards.map { it.delete_prefix(GUARD_OPENING).delete_suffix(GUARD_CLOSING) }

    conditions.select { it.scan(GUARD_OPERATOR).length == 1 }.map { it.split(GUARD_OPERATOR).map(&:strip) }
  end
end
