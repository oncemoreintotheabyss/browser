# frozen_string_literal: true

# Reads the few JavaScript literals the ported tests are made of, as source
# text. Nothing is evaluated: a string literal is kept as the text between
# its quotes, escapes and all, and the Swift tests decode it.
class JavaScriptScanner
  def initialize(text)
    @text = text
  end

  # The source text between the quotes of the string literal at `position`,
  # and the position after it, or nil.
  def string_literal(position)
    position = skip_space(position)
    quote = @text[position]
    return unless ['"', "'"].include?(quote)

    index = position + 1
    while index < @text.length && @text[index] != quote
      return if @text[index] == "\n"

      index += @text[index] == '\\' ? 2 : 1
    end
    return if index >= @text.length

    [@text[(position + 1)...index], index + 1]
  end

  # The body and flags of the regular expression literal at `position`, and
  # the position after it, or nil.
  def regular_expression_literal(position)
    position = skip_space(position)
    return unless @text[position] == '/'

    index = regular_expression_body_end(position + 1)
    return if index.nil?

    flags = @text[(index + 1)..][/\A[a-z]*/]
    [@text[(position + 1)...index], flags, index + 1 + flags.length]
  end

  # The items of the array literal at `position`, each a string literal's
  # source text or nil for `undefined`, and the position after it; nil if
  # any item is something else.
  def array_of_strings(position)
    position = skip_space(position)
    return unless @text[position] == '['

    position = skip_space(position + 1)
    return [[], position + 1] if @text[position] == ']'

    array_items(position)
  end

  def skip_space(position)
    position += 1 while position < @text.length && @text[position].match?(/\s/)
    position
  end

  private

  # The items from `position` to the closing bracket, and the position after it.
  def array_items(position)
    items = []
    loop do
      item, position = array_item(position)
      return if position.nil?

      items << item
      position = skip_space(position)
      return [items, position + 1] if @text[position] == ']'
      return unless @text[position] == ','

      position += 1
    end
  end

  def array_item(position)
    position = skip_space(position)
    return [nil, position + 9] if @text[position, 9] == 'undefined'

    string_literal(position)
  end

  def regular_expression_body_end(index)
    in_class = false
    while index < @text.length
      character = @text[index]
      return if character == "\n"
      return index if character == '/' && !in_class

      in_class = class_state(character, in_class)
      index += character == '\\' ? 2 : 1
    end
    nil
  end

  def class_state(character, in_class)
    return true if character == '['
    return false if character == ']'

    in_class
  end
end
