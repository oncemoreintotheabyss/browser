# frozen_string_literal: true

require_relative 'asserted_pairs'
require_relative 'function_call'
require_relative 'number_source'
require_relative 'string_literal'

# test/built-ins/parseFloat/*.js. A case either expects a Number, or expects
# the same result as parsing another String (`sameAs`), as in
# `parseFloat(" 1.1") !== parseFloat("1.1")`.
class ParseFloat
  FOLDER = 'test/built-ins/parseFloat'

  attr_reader :skipped

  def initialize(suite_root:)
    @suite_root = suite_root
    @skipped = []
  end

  def description = 'parseFloat applied to a String.'
  def fixture_name = 'parse-float.json'

  def cases
    files = Dir.glob('*.js', base: File.join(@suite_root, FOLDER)).sort

    files.flat_map { cases_in(it) }
  end

  private

  def cases_in(file_name)
    source = File.read(File.join(@suite_root, FOLDER, file_name))
    pairs = AssertedPairs.new(source).pairs

    pairs.filter_map { |actual, expected| ported(actual:, expected:, file_name:) }
  end

  def ported(actual:, expected:, file_name:)
    string = string_argument(actual)
    outcome = outcome(expected)
    return { file: "#{FOLDER}/#{file_name}", string: }.merge(outcome) unless string.nil? || outcome.nil?

    @skipped << "#{file_name}: #{actual} == #{expected}" if actual.include?('parseFloat(')
    nil
  end

  def outcome(expected)
    number = NumberSource.new(expected).fixture_text
    return { expected: number } unless number.nil?

    other_string = string_argument(expected)
    { sameAs: other_string } unless other_string.nil?
  end

  # The String passed in `parseFloat("...")`, or nil for anything else.
  def string_argument(source)
    arguments = FunctionCall.new(source:, name: 'parseFloat').arguments
    return unless arguments&.length == 1

    StringLiteral.new(arguments.first).value
  end
end
