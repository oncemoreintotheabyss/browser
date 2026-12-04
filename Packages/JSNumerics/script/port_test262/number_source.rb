# frozen_string_literal: true

# The source text of a JavaScript expression a test uses as a Number, turned
# into the text a fixture stores. Only plain decimal literals and the named
# constants are understood; anything else is not ported.
class NumberSource
  CONSTANTS = {
    '+Infinity'                => 'Infinity',
    '-Infinity'                => '-Infinity',
    '-NaN'                     => 'NaN',
    'Infinity'                 => 'Infinity',
    'NaN'                      => 'NaN',
    'Number.MAX_VALUE'         => '1.7976931348623157e+308',
    'Number.MIN_VALUE'         => '5e-324',
    'Number.NEGATIVE_INFINITY' => '-Infinity',
    'Number.NaN'               => 'NaN',
    'Number.POSITIVE_INFINITY' => 'Infinity'
  }.freeze
  DECIMAL_LITERAL_CHARACTERS = '0123456789.eE+-'

  def initialize(source)
    @source = unwrapped(source.strip)
  end

  def fixture_text
    return CONSTANTS.fetch(@source) if CONSTANTS.key?(@source)
    return unless decimal_literal?

    @source
  end

  private

  def decimal_literal?
    return false if @source.empty? || @source.start_with?('--', '++', 'e', 'E') || legacy_literal?

    @source.delete(DECIMAL_LITERAL_CHARACTERS).empty? && @source.count('0123456789').positive?
  end

  # `010` is 8 and `08` is a legacy form: neither is a plain decimal literal.
  def legacy_literal?
    unsigned = @source.delete_prefix('-').delete_prefix('+')

    unsigned.start_with?('0') && ('0'..'9').cover?(unsigned[1])
  end

  # `(1.5)` and `new Number(1.5)` are the number 1.5 as far as these tests go.
  # `1.` is the literal 1 followed by a member access dot, as in `1..toString()`.
  def unwrapped(source)
    return unwrapped(source[1...-1].strip) if source.start_with?('(') && source.end_with?(')')
    return unwrapped(source.delete_prefix('new Number').strip) if source.start_with?('new Number(')
    return source.delete_suffix('.') if source.end_with?('.') && source.count('.') == 1

    source
  end
end
