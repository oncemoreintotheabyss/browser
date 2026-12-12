# frozen_string_literal: true

require 'fileutils'
require 'tmpdir'
require_relative '../../script/lib/conformance/history_folder'

RSpec.describe Conformance::HistoryFolder do
  let(:fixtures) { File.expand_path('../fixtures/conformance/history', __dir__) }

  def snapshot(commit:, time:)
    areas = [Conformance::Count.new(name: 'HTML', passing: 10_950, total: 10_950)]
    Conformance::Snapshot.new(areas:, commit:, time:)
  end

  describe '#snapshots' do
    it 'reads every snapshot, oldest first' do
      expect(described_class.new(fixtures).snapshots.map(&:commit)).to eq(%w[0123abc abc1234])
    end

    it 'is empty when there is no folder yet' do
      expect(described_class.new(File.join(fixtures, 'missing')).snapshots).to be_empty
    end
  end

  describe '#record' do
    let(:directory) { Dir.mktmpdir }
    let(:folder) { File.join(directory, 'history').tap { FileUtils.cp_r(fixtures, it) } }

    after { FileUtils.remove_entry(directory) }

    it 'adds a file for the snapshot' do
      described_class.new(folder).record(snapshot(commit: 'fedcba9', time: '2026-12-05T08:30:00Z'))

      expect(Dir.children(folder).sort)
        .to eq(%w[20261126T120000Z-0123abc.json 20261203T120000Z-abc1234.json 20261205T083000Z-fedcba9.json])
    end

    it 'replaces an earlier snapshot of the same commit' do
      described_class.new(folder).record(snapshot(commit: 'abc1234', time: '2026-12-05T08:30:00Z'))

      expect(described_class.new(folder).snapshots.map { [it.commit, it.time, it.total.passing] })
        .to eq([['0123abc', '2026-11-26T12:00:00Z', 11_000], ['abc1234', '2026-12-05T08:30:00Z', 10_950]])
    end

    it 'adds nothing when the counts are the same as the latest snapshot' do
      latest = described_class.new(folder).snapshots.last
      described_class.new(folder).record(latest.with(commit: 'fedcba9', time: '2026-12-05T08:30:00Z'))

      expect(Dir.children(folder).sort).to eq(%w[20261126T120000Z-0123abc.json 20261203T120000Z-abc1234.json])
    end

    it 'creates the folder when there is none yet' do
      new_folder = File.join(directory, 'new')
      described_class.new(new_folder).record(snapshot(commit: 'fedcba9', time: '2026-12-05T08:30:00Z'))

      expect(Dir.children(new_folder)).to eq(['20261205T083000Z-fedcba9.json'])
    end
  end
end
