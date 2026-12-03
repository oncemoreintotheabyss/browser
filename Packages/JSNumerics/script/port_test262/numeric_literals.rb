# frozen_string_literal: true

require_relative 'asserted_pairs'
require_relative 'number_source'

# test/language/literals/numeric/**/*.js. Three kinds of case come out:
#
# - `expected` or `sameAs`: the literal's value, from an assertion such as
#   `assert.sameValue(1_0, 10)` or `assert.sameValue(0b0_1, 0b01)`;
# - `invalid`: the literal is the last line of a test that must fail to parse;
# - `legacy`: likewise, but the test only fails in strict mode, so the literal
#   is valid and is one of the legacy forms.
#
# Tests whose point lies outside the literal itself (a unicode escape, an
# identifier right after it, a statement around it) are not ported.
class NumericLiterals
  FOLDER = 'test/language/literals/numeric'
  LITERAL_CHARACTERS = [*'0'..'9', *'a'..'z', *'A'..'Z', '_', '.', '+', '-'].freeze
  LITERAL_STARTS = [*'0'..'9', '.'].freeze

  attr_reader :skipped

  def initialize(suite_root:)
    @suite_root = suite_root
    @skipped = []
  end

  def description = 'NumericLiteral: the value of a literal, and which source text is not one.'
  def fixture_name = 'numeric-literals.json'

  def cases
    files = Dir.glob('**/*.js', base: File.join(@suite_root, FOLDER)).sort

    files.flat_map { cases_in(it) }
  end

  private

  def cases_in(file_name)
    source = File.read(File.join(@suite_root, FOLDER, file_name))
    file = "#{FOLDER}/#{file_name}"
    return [syntax_error_case(source:, file:)].compact if source.include?("\nnegative:")

    pairs = AssertedPairs.new(source).pairs
    pairs.filter_map { |actual, expected| value_case(actual:, expected:, file:) }
  end

  def syntax_error_case(source:, file:)
    literal = source.lines.map(&:strip).reject(&:empty?).last.delete_suffix(';')
    unless literal?(literal)
      @skipped << "#{file}: #{literal}"
      return
    end

    outcome = source.include?('onlyStrict') ? { legacy: true } : { invalid: true }
    { file:, literal: }.merge(outcome)
  end

  def value_case(actual:, expected:, file:)
    outcome = outcome(expected)
    return { file:, literal: actual }.merge(outcome) if literal?(actual) && !outcome.nil?

    @skipped << "#{file}: #{actual} == #{expected}"
    nil
  end

  def outcome(expected)
    number = NumberSource.new(expected).fixture_text
    return { expected: number } unless number.nil?

    { sameAs: expected } if literal?(expected)
  end

  def literal?(source)
    LITERAL_STARTS.include?(source[0]) && source.chars.all? { LITERAL_CHARACTERS.include?(it) }
  end
end
