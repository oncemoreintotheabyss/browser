# frozen_string_literal: true

require_relative 'argument_list'
require_relative 'javascript_text'

# Finds the calls to one function in JavaScript source text and splits each
# call's arguments, without evaluating anything.
class CallScanner
  IDENTIFIER_CHARACTERS = [*'a'..'z', *'A'..'Z', *'0'..'9', '_', '$', '.'].freeze

  def initialize(source:, callee:)
    @text = JavaScriptText.new(source)
    @opening = "#{callee}("
  end

  # The argument lists of every call, each a list of source strings.
  def calls
    found = []
    position = 0
    position = visit(position, found:) while position < @text.length
    found
  end

  private

  # Adds the call at `position` to `found`, if one starts there, and returns
  # the position to carry on from.
  def visit(position, found:)
    return @text.after(position) unless call_at?(position)

    list = ArgumentList.new(text: @text, start: position + @opening.length)
    found << list.arguments
    list.finish
  end

  def call_at?(position)
    return false unless @text[position, @opening.length] == @opening

    position.zero? || !IDENTIFIER_CHARACTERS.include?(@text[position - 1])
  end
end
