# frozen_string_literal: true

require_relative '../../../script/lib/conformance/result'
require_relative '../../../script/lib/conformance/site/tally'

RSpec.describe Conformance::Site::Tally do
  let(:fixtures) { File.expand_path('../../fixtures/conformance-site/results', __dir__) }

  def tally(file) = described_class.of(Conformance::Result.read(File.join(fixtures, file)))

  describe '.of' do
    it 'splits a result into passing, failing, and not run yet' do
      expect(tally('Alpha/wpt-fetch-one.json')).to have_attributes(passing: 3, failing: 2, not_run: 2, known: true)
    end

    it 'counts nothing as not run, and is not known, when the result has no upstream total' do
      expect(tally('Beta/test262-built-ins.json')).to have_attributes(passing: 10, failing: 2, not_run: 0, known: false)
    end
  end

  describe '#+' do
    it 'adds the counts, and is known only when both are' do
      sum = tally('Alpha/wpt-fetch-one.json') + tally('Beta/test262-built-ins.json')

      expect(sum).to have_attributes(passing: 13, failing: 4, not_run: 2, known: false, upstream: 19)
    end
  end

  describe '#share' do
    it 'is the passing tests over the upstream total' do
      expect(tally('Alpha/wpt-fetch-one.json').share).to eq(Rational(3, 7))
    end

    it 'is zero when there are no upstream tests' do
      expect(described_class.zero.share).to eq(0)
    end
  end

  describe '#complete?' do
    it 'is true when every upstream test passes' do
      expect(tally('Alpha/wpt-fetch-two.json')).to be_complete
    end

    it 'is false while a test fails' do
      expect(tally('Alpha/wpt-fetch-one.json')).not_to be_complete
    end

    it 'is false while a test has not run' do
      expect(tally('Alpha/wpt-referrer-policy.json')).not_to be_complete
    end

    it 'is false when the upstream total is not known' do
      expect(tally('Gamma/webidl2-syntax.json') + tally('Beta/test262-built-ins.json')).not_to be_complete
    end
  end
end
