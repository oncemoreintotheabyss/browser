# frozen_string_literal: true

require 'fileutils'

module Journal
  # A title that cannot become a journal post.
  class InvalidPost < StandardError; end

  # One journal post: a Markdown file of its own, named by the time it was
  # written and its title, so that two pull requests never edit the same file.
  module Post
    FOLDER = File.join('docs', 'journal')
    SLUG_WORDS = 8

    module_function

    # Writes a new post holding only its title, and returns its path.
    def add(directory:, title:, time: Time.now)
      heading = heading(title)
      FileUtils.mkdir_p(directory)
      path = unused_path(directory, "#{time.utc.strftime('%Y%m%dT%H%M%SZ')}-#{slug(title)}")
      File.write(path, "# #{heading}\n")
      path
    end

    def heading(title)
      stripped = title.strip.delete_prefix('#').strip
      raise InvalidPost, 'a post needs a title' if stripped.empty?
      raise InvalidPost, 'a title is one line' if stripped.include?("\n")

      stripped
    end

    def slug(title)
      words = title.downcase.scan(/[a-z0-9]+/).first(SLUG_WORDS)
      words.empty? ? 'post' : words.join('-')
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
