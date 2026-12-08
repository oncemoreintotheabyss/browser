# frozen_string_literal: true

require_relative '../../script/lib/conformance/coverage'

RSpec.describe Conformance::Coverage do
  def coverage(passing:, upstream:, known: true) = described_class.new(name: 'CSS', passing:, upstream:, known:)

  it 'is complete when every upstream test passes' do
    expect(coverage(passing: 291, upstream: 291)).to be_complete
  end

  it 'is not complete when its upstream total is not known, even if every test that ran passes' do
    expect(coverage(passing: 767, upstream: 767, known: false)).not_to be_complete
  end

  it 'counts the tests still to go' do
    expect(coverage(passing: 4158, upstream: 4165).to_go).to eq(7)
  end

  it 'gives the share of upstream tests that pass, rounded down' do
    expect(coverage(passing: 4158, upstream: 4165).percent).to eq('99.8%')
  end

  it 'writes an upstream total that is only a lower bound with a sign' do
    expect([coverage(passing: 1, upstream: 1234, known: false).upstream_label,
            coverage(passing: 1, upstream: 1234).upstream_label]).to eq(['≥ 1,234', '1,234'])
  end

  describe '#status' do
    it 'is a check mark when complete, the count to go when known, and subset otherwise' do
      statuses = [coverage(passing: 5, upstream: 5), coverage(passing: 3, upstream: 5),
                  coverage(passing: 5, upstream: 5, known: false)].map(&:status)

      expect(statuses).to eq(['✅', '2 to go', 'subset'])
    end
  end
end
