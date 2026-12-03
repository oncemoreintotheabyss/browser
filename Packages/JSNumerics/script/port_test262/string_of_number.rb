# frozen_string_literal: true

require_relative 'number_source'

# test/built-ins/String/S9.8.1_A*.js: ToString applied to the Number type,
# written upstream as `if (String(1e21) !== "1e+21") {`.
class StringOfNumber
  FOLDER = 'test/built-ins/String'
  OPENING = 'if (String('
  MIDDLE = ') !== "'
  CLOSING = '") {'

  def initialize(suite_root:)
    @suite_root = suite_root
  end

  def description = 'ToString applied to the Number type: Number::toString with radix 10.'
  def fixture_name = 'number-to-string.json'
  def skipped = []

  def cases
    files = Dir.glob('S9.8.1_A*.js', base: File.join(@suite_root, FOLDER)).sort

    files.flat_map { cases_in(it) }
  end

  private

  def cases_in(file_name)
    lines = File.readlines(File.join(@suite_root, FOLDER, file_name), chomp: true)

    lines.filter_map do |line|
      next unless line.start_with?(OPENING) && line.end_with?(CLOSING) && line.include?(MIDDLE)

      source, expected = line.delete_prefix(OPENING).delete_suffix(CLOSING).split(MIDDLE, 2)
      number = NumberSource.new(source).fixture_text
      next if number.nil?

      { file: "#{FOLDER}/#{file_name}", number:, expected: }
    end
  end
end
