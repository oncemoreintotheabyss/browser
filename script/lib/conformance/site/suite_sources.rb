# frozen_string_literal: true

require 'shellwords'

module Conformance
  module Site
    # Where each upstream suite lives, read from the packages' `script/bootstrap`
    # calls to `script/fetch-suite <name> <git-url> <commit>`, for links to a
    # test's source at the commit its result came from.
    class SuiteSources
      def initialize(root:)
        @urls = {}
        Dir.glob(File.join(root, 'Packages', '*', 'script', 'bootstrap')).each { read(it) }
      end

      # A link to `path` in `suite` at `revision`, or nil for a suite not in git.
      def link(suite:, revision:, path:)
        url = @urls[suite]
        return nil unless url&.start_with?('https://github.com/')

        "#{url}/blob/#{revision}/#{path}"
      end

      # The suite at `revision`, or nil for a suite not in git.
      def suite_link(suite:, revision:)
        url = @urls[suite]
        url&.start_with?('https://github.com/') ? "#{url}/tree/#{revision}" : nil
      end

      private

      def read(bootstrap)
        script = File.read(bootstrap).gsub("\\\n", ' ')
        script.each_line do |line|
          words = Shellwords.split(line.sub(/#.*/, ''))
          index = words.index { it.end_with?('fetch-suite') }
          next unless index && words.length > index + 2

          @urls[words[index + 1]] ||= words[index + 2]
        end
      rescue ArgumentError
        nil
      end
    end
  end
end
