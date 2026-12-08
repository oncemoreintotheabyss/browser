# frozen_string_literal: true

require 'json'
require_relative '../../script/lib/conformance/snapshot'
require_relative '../../script/lib/conformance/summary'

RSpec.describe Conformance::Snapshot do
  let(:fixtures) { File.expand_path('../fixtures/conformance/history', __dir__) }
  let(:file) { File.join(fixtures, '20261203T120000Z-abc1234.json') }
  let(:snapshot) { described_class.from_data(JSON.parse(File.read(file))) }

  it 'reads the counts by area' do
    expect(snapshot.areas.map { [it.name, it.passing, it.total] })
      .to eq([['HTML', 10_916, 10_950], ['URL and encoding', 897, 900]])
  end

  it 'adds the areas up to a total' do
    expect(snapshot.total).to eq(Conformance::Count.new(name: 'Total', passing: 11_813, total: 11_850))
  end

  it 'has the date of its time' do
    expect(snapshot.date).to eq('2026-12-03')
  end

  it 'is named for its time and commit, so two snapshots never share a file' do
    expect(snapshot.file_name).to eq('20261203T120000Z-abc1234.json')
  end

  it 'writes the data it was read from' do
    expect(snapshot.generate).to eq(File.read(file))
  end

  it 'takes the counts by area from a summary' do
    summary = Conformance::Summary.load([File.expand_path('../fixtures/conformance/results', __dir__)])

    expect(described_class.take(commit: 'abc1234', summary:, time: '2026-12-03T12:00:00Z')).to eq(snapshot)
  end
end
