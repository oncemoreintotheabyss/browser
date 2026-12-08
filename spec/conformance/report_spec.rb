# frozen_string_literal: true

require_relative '../../script/lib/conformance/history_folder'
require_relative '../../script/lib/conformance/report'
require_relative '../../script/lib/conformance/summary'

RSpec.describe Conformance::Report do
  let(:fixtures) { File.expand_path('../fixtures/conformance', __dir__) }

  it 'shows the totals by area, every result, and the history' do
    summary = Conformance::Summary.load([File.join(fixtures, 'results')])
    snapshots = Conformance::HistoryFolder.new(File.join(fixtures, 'history')).snapshots

    expect(described_class.new(snapshots:, summary:).to_s).to eq(File.read(File.join(fixtures, 'CONFORMANCE.md')))
  end
end
