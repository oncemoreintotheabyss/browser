# frozen_string_literal: true

require_relative '../../script/lib/conformance/history_folder'
require_relative '../../script/lib/conformance/line_chart'

RSpec::Matchers.define_negated_matcher :exclude, :include

RSpec.describe Conformance::LineChart do
  let(:fixtures) { File.expand_path('../fixtures/conformance', __dir__) }
  let(:snapshots) { Conformance::HistoryFolder.new(File.join(fixtures, 'history')).snapshots }

  def count(passing) = Conformance::Count.new(name: 'CSS', passing:, total: 1_000)

  it 'draws how many tests pass at each snapshot' do
    chart = described_class.new(title: 'Total', points: snapshots.map { [it.date, it.total] })

    expect(chart.to_s).to eq(File.read(File.join(fixtures, 'charts', 'total.svg')))
  end

  it 'starts the line at the first snapshot with results' do
    chart = described_class.new(title: 'CSS', points: [['2026-12-01', nil], ['2026-12-02', count(10)],
                                                       ['2026-12-03', count(20)]])

    expect(chart.to_s).to include('<polyline class="line" points="284.0,116.0 512.0,60.0"/>')
  end

  it 'draws one snapshot as a dot, without a wash' do
    chart = described_class.new(title: 'CSS', points: [['2026-12-01', count(10)]])

    expect(chart.to_s).to include('<circle class="dot" cx="284"').and(exclude('class="wash"'))
  end

  it 'says so when there are no results yet' do
    chart = described_class.new(title: 'CSS', points: [['2026-12-01', nil]])

    expect(chart.to_s).to include('<title>CSS: no results yet</title>').and(exclude('<polyline'))
  end

  it 'escapes the title' do
    chart = described_class.new(title: 'URL & encoding', points: [['2026-12-01', count(10)]])

    expect(chart.to_s).to include('<text class="title" x="16" y="24">URL &amp; encoding</text>')
  end
end
