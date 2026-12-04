# frozen_string_literal: true

require_relative '../../script/lib/conformance/summary'

RSpec.describe Conformance::Summary do
  let(:fixtures) { File.expand_path('../fixtures/conformance', __dir__) }
  let(:summary) { described_class.load([File.join(fixtures, 'results')]) }

  describe '.load' do
    it 'reads every results file under the folders, sorted by package and name' do
      names = summary.rows.map { [it.package, it.name] }

      expect(names).to eq(
        [
          ['HTMLParser', 'html5lib-tests tokenizer'],
          ['HTMLParser', 'wpt tree construction'],
          ['WebURL', 'wpt urltestdata']
        ]
      )
    end

    it 'rejects two results with the same package and name' do
      folders = [File.join(fixtures, 'results'), File.join(fixtures, 'results/HTMLParser')]

      expect { described_class.load(folders) }
        .to raise_error(Conformance::InvalidResult, /html5lib-tests tokenizer.*twice/)
    end
  end

  describe '#areas' do
    it 'adds up the passing and total counts of each area, sorted by area' do
      areas = summary.areas.map { [it.name, it.passing, it.total] }

      expect(areas).to eq([['HTML', 10_916, 10_950], ['URL and encoding', 897, 900]])
    end
  end

  describe '#total' do
    it 'adds up every result' do
      expect(summary.total).to have_attributes(passing: 11_813, total: 11_850)
    end
  end
end
