# frozen_string_literal: true

require_relative 'argument_list'
require_relative 'javascript_text'

# Source text that may be, in full, one call to a named function.
class FunctionCall
  def initialize(source:, name:)
    @source = source.strip
    @opening = "#{name}("
  end

  # The source text of each argument, or nil when the source is anything but
  # a single call to the function.
  def arguments
    return unless @source.start_with?(@opening) && @source.end_with?(')')

    list = ArgumentList.new(text: JavaScriptText.new(@source), start: @opening.length)
    list.arguments if list.finish == @source.length
  end
end
