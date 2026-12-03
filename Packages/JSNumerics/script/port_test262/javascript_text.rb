# frozen_string_literal: true

# JavaScript source text, with just enough of the lexical grammar to step over
# comments and string literals as single items. Nothing is evaluated.
class JavaScriptText
  QUOTES = ['"', "'", '`'].freeze

  def initialize(source)
    @source = source
  end

  def length = @source.length
  def [](...) = @source.[](...)

  # The position after whatever starts at `position`: a comment, a string
  # literal, or one character.
  def after(position)
    two = @source[position, 2]
    return @source.index("\n", position) || @source.length if two == '//'
    return (@source.index('*/', position) || @source.length) + 2 if two == '/*'
    return after_string(position) if QUOTES.include?(@source[position])

    position + 1
  end

  private

  def after_string(position)
    quote = @source[position]
    position += 1
    position += @source[position] == '\\' ? 2 : 1 while position < @source.length && @source[position] != quote
    position + 1
  end
end
