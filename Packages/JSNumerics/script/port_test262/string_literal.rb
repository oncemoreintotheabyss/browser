# frozen_string_literal: true

# The source text of a JavaScript string literal, and the String value it
# denotes. Only a single literal is understood, not a concatenation.
class StringLiteral
  SIMPLE_ESCAPES = {
    '0' => "\0",
    'b' => "\b",
    'f' => "\f",
    'n' => "\n",
    'r' => "\r",
    't' => "\t",
    'v' => "\v"
  }.freeze

  def initialize(source)
    @source = source.strip
  end

  # The value as UTF-16 code units, or nil when the source is not one string
  # literal.
  def code_units
    return unless literal?

    units = []
    position = 1
    while position < @source.length - 1
      consumed, decoded = decode(position)
      units.concat(decoded)
      position += consumed
    end
    units
  end

  # The value as a String that JSON can hold, or nil when the source is not
  # one string literal or its value has a lone surrogate.
  def value
    units = code_units
    return if units.nil?

    units.pack('n*').force_encoding(Encoding::UTF_16BE).encode(Encoding::UTF_8)
  rescue EncodingError
    nil
  end

  private

  def literal?
    quote = @source[0]
    return false unless ['"', "'"].include?(quote) && @source.length >= 2 && @source[-1] == quote

    # A quote of the same kind inside means this is `"a" + "b"` or similar.
    body = @source[1...-1].gsub('\\\\', '').gsub("\\#{quote}", '')
    !body.include?(quote)
  end

  # How many source characters the item at `position` takes, and its code units.
  def decode(position)
    return [1, @source[position].encode('UTF-16BE').unpack('n*')] unless @source[position] == '\\'

    escape = @source[position + 1]
    case escape
    when 'u' then [6, [Integer(@source[position + 2, 4], 16)]]
    when 'x' then [4, [Integer(@source[position + 2, 2], 16)]]
    else [2, SIMPLE_ESCAPES.fetch(escape, escape).unpack('U*')]
    end
  end
end
