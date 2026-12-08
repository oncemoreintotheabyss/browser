# frozen_string_literal: true

require_relative '../../script/lib/conformance/chart_set'
require_relative '../../script/lib/conformance/history_folder'

RSpec.describe Conformance::ChartSet do
  let(:fixtures) { File.expand_path('../fixtures/conformance', __dir__) }
  let(:snapshots) { Conformance::HistoryFolder.new(File.join(fixtures, 'history')).snapshots }

  it 'names a chart file for an area' do
    expect(described_class.file_name('URL and encoding')).to eq('url-and-encoding.svg')
  end

  it 'has a chart in total and one per area' do
    expect(described_class.new(snapshots).files.keys).to eq(%w[total.svg html.svg url-and-encoding.svg])
  end

  it 'draws the total' do
    expect(described_class.new(snapshots).files.fetch('total.svg'))
      .to eq(File.read(File.join(fixtures, 'charts', 'total.svg')))
  end

  it 'draws an area' do
    expect(described_class.new(snapshots).files.fetch('html.svg')).to include('<title>HTML: 10,916 of 10,950')
  end
end
