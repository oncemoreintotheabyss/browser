# frozen_string_literal: true

require_relative 'asserted_pairs'
require_relative 'function_call'
require_relative 'number_source'
require_relative 'string_literal'

# test/built-ins/Number/prototype/<method>/*.js: a method of Number.prototype
# called on a Number with at most one Number argument and compared with a
# String, as in `assert.sameValue((123.456).toExponential(1), "1.2e+2")`.
# `argument` is null where the call passes none or passes `undefined`.
class NumberMethod
  attr_reader :skipped, :fixture_name

  def initialize(suite_root:, method:, fixture_name:)
    @suite_root = suite_root
    @method = method
    @fixture_name = fixture_name
    @folder = "test/built-ins/Number/prototype/#{method}"
    @skipped = []
  end

  def description = "Number.prototype.#{@method} applied to a Number, with an argument that is a Number or absent."

  def cases
    files = Dir.glob('*.js', base: File.join(@suite_root, @folder)).sort

    files.flat_map { cases_in(it) }
  end

  private

  def cases_in(file_name)
    source = File.read(File.join(@suite_root, @folder, file_name))
    pairs = AssertedPairs.new(source).pairs

    pairs.filter_map { |actual, expected| ported(actual:, expected:, file_name:) }
  end

  def ported(actual:, expected:, file_name:)
    call = call(actual)
    expected_string = StringLiteral.new(expected).value
    file = "#{@folder}/#{file_name}"
    return { file: }.merge(call, expected: expected_string) unless call.nil? || expected_string.nil?

    @skipped << "#{file_name}: #{actual} == #{expected}" if actual.include?(".#{@method}(")
    nil
  end

  # The receiver and argument of `receiver.method(argument)`, or nil when
  # either is not written as a Number.
  def call(source)
    receiver, found, rest = source.rpartition(".#{@method}(")
    return if found.empty?

    number = NumberSource.new(receiver).fixture_text
    arguments = FunctionCall.new(source: "#{@method}(#{rest}", name: @method).arguments
    return if number.nil? || arguments.nil? || arguments.length > 1

    with_argument(number:, argument_source: arguments.first)
  end

  def with_argument(number:, argument_source:)
    return { number:, argument: nil } if argument_source.nil? || argument_source == 'undefined'

    argument = NumberSource.new(argument_source).fixture_text
    { number:, argument: } unless argument.nil?
  end
end
