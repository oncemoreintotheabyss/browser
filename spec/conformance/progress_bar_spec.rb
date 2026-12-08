# frozen_string_literal: true

require_relative '../../script/lib/conformance/count'
require_relative '../../script/lib/conformance/progress_bar'

RSpec.describe Conformance::ProgressBar do
  def bar(passing, total) = described_class.new(Conformance::Count.new(name: 'Total', passing:, total:), width: 4).to_s

  it 'is empty when nothing passes' do
    expect(bar(0, 10)).to eq('░░░░')
  end

  it 'is full only when every test passes' do
    expect(bar(10, 10)).to eq('████')
  end

  it 'draws a partial cell in eighths, rounded down' do
    expect(bar(5, 8)).to eq('██▌░')
  end

  it 'never looks full while a test fails' do
    expect(bar(999, 1000)).to eq('███▉')
  end
end
