# frozen_string_literal: true

require 'fileutils'

module Decisions
  # A title that cannot become a decision.
  class InvalidDecision < StandardError; end

  # One design decision of a package or app: a Markdown file of its own in
  # the folder's decisions/, named by its title, so that two pull requests
  # never edit the same file. The folder is the index; there is no list.
  module Decision
    FOLDER = 'decisions'
    SLUG_WORDS = 10

    module_function

    # Writes a new decision holding only its title, and returns its path.
    # A title whose file exists is refused: that decision is edited in place.
    def add(directory:, title:)
      heading = heading(title)
      path = File.join(directory, "#{slug(heading)}.md")
      raise InvalidDecision, "#{path} already exists: edit that decision instead" if File.exist?(path)

      FileUtils.mkdir_p(directory)
      File.write(path, "# #{heading}\n")
      path
    end

    def heading(title)
      stripped = title.strip.delete_prefix('#').strip
      raise InvalidDecision, 'a decision needs a title' if stripped.empty?
      raise InvalidDecision, 'a title is one line' if stripped.include?("\n")
      raise InvalidDecision, 'a title needs a letter or a digit' if slug(stripped).empty?

      stripped
    end

    def slug(title) = title.downcase.scan(/[a-z0-9]+/).first(SLUG_WORDS).join('-')

    # What is wrong with a decision file's text, as phrases that finish
    # "a decision file ...". Empty when nothing is.
    def problems(text)
      lines = text.lines
      headings = outside_code(lines).count { it.start_with?('# ') }
      problems = []
      problems << 'starts with a "# " heading' unless lines.first&.start_with?('# ')
      problems << 'has one "# " heading' unless headings == 1
      problems << 'ends with a newline' unless text.end_with?("\n")
      problems
    end

    # The lines not inside a fenced code block, where "# " is a comment.
    def outside_code(lines)
      fenced = false
      lines.reject do |line|
        fence = line.start_with?('```')
        fenced = !fenced if fence
        fence || fenced
      end
    end
  end
end
