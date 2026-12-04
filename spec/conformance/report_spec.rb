# frozen_string_literal: true

require_relative '../../script/lib/conformance/history'
require_relative '../../script/lib/conformance/report'
require_relative '../../script/lib/conformance/summary'

RSpec.describe Conformance::Report do
  let(:fixtures) { File.expand_path('../fixtures/conformance', __dir__) }

  it 'shows the totals by area, every result, and the history' do
    summary = Conformance::Summary.load([File.join(fixtures, 'results')])
    history = Conformance::History.new(
      [
        Conformance::HistoryEntry.new(commit: 'abc1234', date: '2026-12-03', passing: 11_813, total: 11_850),
        Conformance::HistoryEntry.new(commit: '0123abc', date: '2026-11-26', passing: 11_000, total: 11_850)
      ]
    )

    expect(described_class.new(history:, summary:).to_s).to eq(File.read(File.join(fixtures, 'CONFORMANCE.md')))
  end
end
