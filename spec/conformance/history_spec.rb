# frozen_string_literal: true

require_relative '../../script/lib/conformance/history'

RSpec.describe Conformance::History do
  let(:history) do
    described_class.new(
      [Conformance::HistoryEntry.new(commit: '0123abc', date: '2026-11-26', passing: 11_000, total: 11_850)]
    )
  end
  let(:count) { Conformance::Count.new(name: 'Total', passing: 11_813, total: 11_850) }

  describe '#record' do
    it 'puts a new update first' do
      updated = history.record(commit: 'abc1234', count:, date: '2026-12-03')

      expect(updated.entries.map { [it.date, it.commit, it.passing] })
        .to eq([['2026-12-03', 'abc1234', 11_813], ['2026-11-26', '0123abc', 11_000]])
    end

    it 'replaces the newest update when it was for the same commit' do
      updated = history.record(commit: '0123abc', count:, date: '2026-11-27')

      expect(updated.entries.map { [it.date, it.commit, it.passing] }).to eq([['2026-11-27', '0123abc', 11_813]])
    end
  end

  describe '.from_data' do
    it 'reads the entries written by #to_data' do
      expect(described_class.from_data(history.to_data)).to eq(history)
    end
  end
end
