# frozen_string_literal: true

require 'fileutils'
require 'json'
require_relative 'snapshot'

module Conformance
  # The report's history, project/conformance/history: one snapshot file per
  # update, so that two branches that both update the report add different
  # files instead of editing the same one.
  class HistoryFolder
    def initialize(path)
      @path = path
    end

    # Oldest first.
    def snapshots
      Dir.glob('*.json', base: @path).sort.map { Snapshot.from_data(JSON.parse(File.read(File.join(@path, it)))) }
    end

    # A rerun for the same commit replaces that commit's snapshot instead of adding one.
    # Counts the same as the latest snapshot's add nothing, so the history has one
    # snapshot per change in the counts rather than one per commit on main.
    def record(snapshot)
      return if snapshots.last&.areas == snapshot.areas

      FileUtils.mkdir_p(@path)
      FileUtils.rm_f(Dir.glob(File.join(@path, "*-#{snapshot.commit}.json")))
      File.write(File.join(@path, snapshot.file_name), snapshot.generate)
    end
  end
end
