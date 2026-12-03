# frozen_string_literal: true

require_relative 'call_scanner'
require_relative 'number_source'
require_relative 'string_literal'

# test/built-ins/Number/S9.3.1_A*.js and string-*.js: ToNumber applied to the
# String type, written upstream as `assert.sameValue(Number("0x10"), 16)` or
# `assert.sameValue(+("0x10"), 16)`.
class StringToNumber
  FOLDER = 'test/built-ins/Number'
  PATTERNS = ['S9.3.1_A*.js', 'string-*.js'].freeze
  WRAPPERS = ['Number(', '+('].freeze

  attr_reader :skipped

  def initialize(suite_root:)
    @suite_root = suite_root
    @skipped = []
  end

  def description = 'ToNumber applied to the String type: StringToNumber.'
  def fixture_name = 'string-to-number.json'

  def cases
    files = PATTERNS.flat_map { Dir.glob(it, base: File.join(@suite_root, FOLDER)) }.sort

    files.flat_map { cases_in(it) }
  end

  private

  def cases_in(file_name)
    source = File.read(File.join(@suite_root, FOLDER, file_name))
    calls = CallScanner.new(source:, callee: 'assert.sameValue').calls

    calls.filter_map { ported(arguments: it, file_name:) }
  end

  def ported(arguments:, file_name:)
    string = string_argument(arguments[0])
    expected = NumberSource.new(arguments[1]).fixture_text
    return { file: "#{FOLDER}/#{file_name}", string:, expected: } unless string.nil? || expected.nil?

    @skipped << "#{file_name}: #{arguments.first(2).join(' == ')}"
    nil
  end

  # The String passed to `Number(...)` or `+(...)`, or nil when the argument
  # is not a single literal that JSON can hold.
  def string_argument(source)
    wrapper = WRAPPERS.find { source.start_with?(it) && source.end_with?(')') }
    return if wrapper.nil?

    literal = source.delete_prefix(wrapper).delete_suffix(')')
    code_units = StringLiteral.new(literal).code_units
    return if code_units.nil?

    code_units.pack('n*').force_encoding(Encoding::UTF_16BE).encode(Encoding::UTF_8)
  rescue EncodingError
    nil
  end
end
