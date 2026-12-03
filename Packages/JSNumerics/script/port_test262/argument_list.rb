# frozen_string_literal: true

# The arguments of one JavaScript call, split at the commas that are not
# inside a nested expression or a string literal.
class ArgumentList
  CLOSERS = { '(' => ')', '[' => ']', '{' => '}' }.freeze

  # The source text of each argument.
  attr_reader :arguments

  # The position after the call's closing parenthesis.
  attr_reader :finish

  # `start` is the position just after the call's opening parenthesis.
  def initialize(text:, start:)
    @text = text
    @arguments = []
    @argument_start = start
    @finish = start
    @expected_closers = [')']
    read
  end

  private

  def read
    until @expected_closers.empty?
      character = @text[@finish]
      raise 'Unterminated call' if character.nil?

      track(character)
      @finish = @text.after(@finish)
    end
    last = @text[@argument_start...(@finish - 1)].strip
    @arguments << last unless last.empty?
  end

  def track(character)
    if CLOSERS.key?(character)
      @expected_closers.push(CLOSERS.fetch(character))
    elsif character == @expected_closers.last
      @expected_closers.pop
    elsif character == ',' && @expected_closers.length == 1
      @arguments << @text[@argument_start...@finish].strip
      @argument_start = @finish + 1
    end
  end
end
