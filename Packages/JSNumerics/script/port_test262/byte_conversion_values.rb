# frozen_string_literal: true

# harness/byteConversionValues.js: the table the TypedArray and DataView tests
# use for ToInt8, ToUint8, ToUint8Clamp, ToInt16, ToUint16, ToInt32, ToUint32.
class ByteConversionValues
  FILE = 'harness/byteConversionValues.js'
  OPERATIONS = {
    toInt8:       'Int8',
    toUint8:      'Uint8',
    toUint8Clamp: 'Uint8Clamped',
    toInt16:      'Int16',
    toUint16:     'Uint16',
    toInt32:      'Int32',
    toUint32:     'Uint32'
  }.freeze

  def initialize(suite_root:)
    lines = File.readlines(File.join(suite_root, FILE), chomp: true)
    without_comments = lines.map { it.split('//').first.to_s.strip }
    @source = without_comments.join(' ')
  end

  def description = 'Integer conversions used by the TypedArray and DataView tests.'
  def fixture_name = 'byte-conversion-values.json'
  def skipped = []

  def cases
    values = array('values')
    expected = OPERATIONS.transform_values { array(it) }

    values.each_index.filter_map do |index|
      # `undefined` is ToNumber's business, not this package's.
      next if values[index] == 'undefined'

      integers = expected.transform_values { Integer(it[index]) }
      { file: FILE, number: values[index] }.merge(integers)
    end
  end

  private

  def array(name)
    opening = "#{name}: ["
    start = @source.index(opening) + opening.length
    finish = @source.index(']', start)

    @source[start...finish].split(',').map(&:strip)
  end
end
