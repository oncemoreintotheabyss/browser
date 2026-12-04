# frozen_string_literal: true

require 'fileutils'
require 'kramdown'
require_relative 'entry'

module Changelog
  # The changelog of one directory (the repo root or a package): its
  # CHANGELOG.md and the fragments waiting in changelog/unreleased/.
  class Collection
    HEADING = 'Unreleased'

    attr_reader :directory

    def initialize(directory)
      @directory = directory
    end

    def changelog_path = File.join(directory, 'CHANGELOG.md')
    def fragment_directory = File.join(directory, Entry::FOLDER)

    # Fragment files, newest first: their names start with the time they were written.
    def fragments = Dir.glob(File.join(fragment_directory, '*.md')).reverse

    # The pending entries, newest first. Raises InvalidEntry for a malformed fragment.
    def entries = fragments.map { Entry.read(it) }

    # Moves every pending entry to the top of the changelog's Unreleased section,
    # newest first, and deletes the fragments it moved.
    def collect
      pending = fragments
      return if pending.empty?

      items = pending.map { Entry.read(it) }
      File.write(changelog_path, with_entries(File.read(changelog_path), items))
      FileUtils.rm(pending)
    end

    private

    # Inserts the items right after the Unreleased heading and its blank line.
    # The heading is found by parsing the Markdown, not by matching text.
    def with_entries(markdown, items)
      lines = markdown.lines
      heading_line = unreleased_heading_line(markdown)
      insert_at = heading_line
      insert_at += 1 while insert_at < lines.length && lines[insert_at].strip.empty?
      (lines[0...insert_at] + items.map { "#{it}\n" } + lines[insert_at..]).join
    end

    # The 1-based line number of the Unreleased heading, which is also the
    # 0-based index of the line after it.
    def unreleased_heading_line(markdown)
      document = Kramdown::Document.new(markdown, input: 'GFM')
      heading = document.root.children.find do |element|
        element.type == :header && element.options[:level] == 2 && element.options[:raw_text].strip == HEADING
      end
      raise InvalidEntry, "#{changelog_path}: no '## #{HEADING}' section to collect into" unless heading

      heading.options[:location]
    end
  end
end
