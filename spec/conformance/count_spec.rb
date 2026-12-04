# frozen_string_literal: true

require_relative '../../script/lib/conformance/count'

RSpec.describe Conformance::Count do
  describe '#percent' do
    it 'shows one decimal' do
      expect(described_class.new(name: 'HTML', passing: 1, total: 3).percent).to eq('33.3%')
    end

    it 'rounds down, so only a full pass shows 100%' do
      expect(described_class.new(name: 'HTML', passing: 9999, total: 10_000).percent).to eq('99.9%')
    end

    it 'shows a full pass as 100%' do
      expect(described_class.new(name: 'HTML', passing: 7, total: 7).percent).to eq('100.0%')
    end
  end
end
