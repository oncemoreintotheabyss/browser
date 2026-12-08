# frozen_string_literal: true

require_relative '../../script/lib/conformance/chart_scale'

RSpec.describe Conformance::ChartScale do
  it 'rounds the top up to a clean step, in about four steps' do
    expect(described_class.new(574_345).ticks).to eq([0, 200_000, 400_000, 600_000])
  end

  it 'uses steps of 2.5 where they fit better' do
    expect(described_class.new(9_000).ticks).to eq([0, 2_500, 5_000, 7_500, 10_000])
  end

  it 'has a top of one when there is nothing to show' do
    expect(described_class.new(0).ticks).to eq([0, 1])
  end

  it 'labels ticks in full on an axis under ten thousand' do
    expect(described_class.new(1_234).labels).to eq(%w[0 500 1,000 1,500])
  end

  it 'labels ticks compactly on an axis that reaches ten thousand' do
    expect(described_class.new(9_000).labels).to eq(%w[0 2.5K 5K 7.5K 10K])
  end

  it 'labels millions compactly' do
    expect(described_class.new(1_900_000).labels).to eq(%w[0 500K 1M 1.5M 2M])
  end
end
