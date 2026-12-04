# frozen_string_literal: true

module Changelog
  # A fragment that cannot become a changelog entry, or a changelog that cannot take one.
  class InvalidEntry < StandardError; end

  # One pending changelog entry: a Markdown file holding a single list item,
  # in a folder of its own so that two pull requests never edit the same file.
  module Entry
    FOLDER = File.join('changelog', 'unreleased')
    SLUG_WORDS = 8

    module_function

    # Writes a new fragment and returns its path.
    def add(directory:, text:, time: Time.now)
      item = list_item(text)
      FileUtils.mkdir_p(directory)
      path = unused_path(directory, "#{time.utc.strftime('%Y%m%dT%H%M%SZ')}-#{slug(item)}")
      File.write(path, "#{item}\n")
      path
    end

    # The list item a fragment holds.
    def read(path)
      lines = File.read(path).lines(chomp: true).reject { it.strip.empty? }
      raise InvalidEntry, "#{path}: a fragment holds exactly one line" unless lines.one?
      unless lines.first.start_with?('- ')
        raise InvalidEntry,
              "#{path}: a fragment is a Markdown list item starting with '- '"
      end

      lines.first
    end

    def list_item(text)
      stripped = text.strip
      raise InvalidEntry, 'an entry cannot be empty' if stripped.empty? || stripped == '-'
      raise InvalidEntry, 'an entry is one line' if stripped.include?("\n")

      stripped.start_with?('- ') ? stripped : "- #{stripped}"
    end

    def slug(item)
      words = item.delete_prefix('- ').downcase.scan(/[a-z0-9]+/).first(SLUG_WORDS)
      words.empty? ? 'entry' : words.join('-')
    end

    # The first of base.md, base-2.md, base-3.md, ... that does not exist yet.
    def unused_path(directory, base)
      path = File.join(directory, "#{base}.md")
      number = 1
      while File.exist?(path)
        number += 1
        path = File.join(directory, "#{base}-#{number}.md")
      end
      path
    end
  end
end

require 'fileutils'
