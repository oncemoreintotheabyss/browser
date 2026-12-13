# frozen_string_literal: true

require_relative '../../script/lib/conformance/summary'

RSpec.describe Conformance::Summary do
  let(:fixtures) { File.expand_path('../fixtures/conformance', __dir__) }
  let(:summary) { described_class.load([File.join(fixtures, 'results')]) }

  describe '.read' do
    it 'reads the results back from the committed data file' do
      read = described_class.read(File.join(fixtures, 'conformance.json'))

      expect(read.results).to eq(summary.results)
    end
  end

  describe '.load' do
    it 'reads every results file under the folders, sorted by package, name, and path' do
      paths = summary.results.map { [it.package, it.path] }

      expect(paths).to eq(
        [
          %w[HTMLParser tokenizer/test1.test],
          %w[HTMLParser tokenizer/test2.test],
          %w[HTMLParser html/syntax/parsing/resources],
          %w[WebURL url/resources/urltestdata.json]
        ]
      )
    end

    it 'rejects two results for the same package, name, and path' do
      folders = [File.join(fixtures, 'results'), File.join(fixtures, 'results/HTMLParser')]

      expect { described_class.load(folders) }
        .to raise_error(Conformance::InvalidResult, %r{html5lib-tests tokenizer.*tokenizer/test1.test.*twice})
    end
  end

  describe '#rows' do
    it 'adds up the results of a package that share a name into one row' do
      rows = summary.rows.map { [it.package, it.name, it.path, it.passing, it.total, it.expected_failures] }

      expect(rows).to eq(
        [
          ['HTMLParser', 'html5lib-tests tokenizer', 'tokenizer', 7026, 7046, 20],
          ['HTMLParser', 'wpt tree construction', 'html/syntax/parsing/resources', 3890, 3904, 14],
          ['WebURL', 'wpt urltestdata', 'url/resources/urltestdata.json', 897, 900, 3]
        ]
      )
    end

    it "keeps the area, suite, and revision of the row's results" do
      expect(summary.rows.first).to have_attributes(
        area: 'HTML', revision: 'c5495c539ca8a79c3c5107f5f14010bcff9a35d5', suite: 'html5lib-tests'
      )
    end
  end

  describe '#rows errors, skips, and errata' do
    it 'adds them up, and the skips of each reason' do
      rows = described_class.load([File.join(fixtures, 'ported')]).rows

      expect(rows.size).to eq(1)
      expect(rows.first).to have_attributes(
        errata: 1, errors: 2, skipped: 7, skip_reasons: { 'needs a test server' => 1, 'needs scripting' => 6 }
      )
    end
  end

  describe '#rows upstream totals' do
    it 'adds up the upstream totals of a row, or has none when a result does not say' do
      expect(summary.rows.map(&:upstream_total)).to eq([7046, nil, 1000])
    end
  end

  describe '#area_coverage' do
    it 'adds up each area against its upstream totals, counting what ran where a result does not say' do
      coverage = summary.area_coverage.map { [it.name, it.passing, it.upstream, it.known] }

      expect(coverage).to eq([['HTML', 10_916, 10_950, false], ['URL and encoding', 897, 1000, true]])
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
