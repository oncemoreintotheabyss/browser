# frozen_string_literal: true

require 'json'

# One fixture file: where its cases came from, and the cases themselves.
class Fixture
  def initialize(cases:, commit:, description:, name:)
    @cases = cases
    @commit = commit
    @description = description
    @name = name
  end

  def write(folder:)
    content = {
      suite:       'https://github.com/tc39/test262',
      commit:      @commit,
      description: @description,
      cases:       @cases
    }
    # Escaped, because many of the strings are invisible white space.
    json = JSON.pretty_generate(content, ascii_only: true)
    File.write(File.join(folder, @name), "#{json}\n")
    puts "wrote #{@name} (#{@cases.length} cases)"
  end
end
