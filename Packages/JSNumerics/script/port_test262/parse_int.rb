# frozen_string_literal: true

require_relative 'asserted_pairs'
require_relative 'function_call'
require_relative 'number_source'
require_relative 'string_literal'

# test/built-ins/parseInt/*.js. A case either expects a Number, or expects the
# same result as another call (`sameAs`), as in
# `parseInt("0X6") === parseInt("6", 16)`. A radix that is not written as an
# integer literal is ToInt32's business and is not ported.
class ParseInt
  FOLDER = 'test/built-ins/parseInt'

  attr_reader :skipped

  def initialize(suite_root:)
    @suite_root = suite_root
    @skipped = []
  end

  def description = 'parseInt applied to a String and a radix that is already an Int32 (0 when absent).'
  def fixture_name = 'parse-int.json'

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
    call = call(actual)
    outcome = outcome(expected)
    return { file: "#{FOLDER}/#{file_name}" }.merge(call, outcome) unless call.nil? || outcome.nil?

    @skipped << "#{file_name}: #{actual} == #{expected}" if actual.include?('parseInt(')
    nil
  end

  def outcome(expected)
    number = NumberSource.new(expected).fixture_text
    return { expected: number } unless number.nil?

    other_call = call(expected)
    { sameAs: other_call } unless other_call.nil?
  end

  # The String and radix of `parseInt("...")` or `parseInt("...", 16)`, or nil
  # for anything else.
  def call(source)
    arguments = FunctionCall.new(source:, name: 'parseInt').arguments
    return unless [1, 2].include?(arguments&.length)

    string = StringLiteral.new(arguments[0]).value
    radix = arguments.length == 2 ? Integer(arguments[1], 10, exception: false) : 0
    { string:, radix: to_int32(radix) } unless string.nil? || radix.nil?
  end

  # ToInt32, which parseInt applies to its radix before anything else: the
  # tests pass radixes such as 4294967298 to show that it wraps to 2.
  def to_int32(integer)
    ((integer + (2**31)) % (2**32)) - (2**31)
  end
end
