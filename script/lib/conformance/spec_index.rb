# frozen_string_literal: true

require 'json'

module Conformance
  # How mature each web spec is upstream, from w3c/browser-specs' index.json:
  # who publishes it, its latest status, and its standing (good, pending, or
  # discontinued). A row of the report names its spec by its shortname.
  class SpecIndex
    # browser-specs at a pinned commit, fetched like a suite by script/fetch-suite.
    SUITE = 'browser-specs'
    REPOSITORY = 'https://github.com/w3c/browser-specs'
    COMMIT = 'f52f9889297d0681247ca82250e7633d023059ff'

    def self.read(file) = new(JSON.parse(File.read(file)))

    def initialize(entries)
      @entries = entries.to_h { [it.fetch('shortname'), it] }
    end

    # "W3C Working Draft", with the standing after it unless it is good; nil
    # for a spec the index does not know.
    def badge(shortname)
      entry = @entries[shortname]
      return nil unless entry

      status = entry.dig('release', 'status') || entry.dig('nightly', 'status')
      badge = [entry['organization'], status].compact.join(' ')
      standing = entry['standing']
      standing == 'good' ? badge : "#{badge} (#{standing})"
    end

    # The shortname as a Markdown link to the spec, or as it is for a spec
    # the index does not know.
    def link(shortname)
      url = @entries.dig(shortname, 'url')
      url ? "[#{shortname}](#{url})" : shortname
    end
  end
end
