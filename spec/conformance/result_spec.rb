# frozen_string_literal: true

require_relative '../../script/lib/conformance/result'

RSpec.describe Conformance::Result do
  let(:fixtures) { File.expand_path('../fixtures/conformance', __dir__) }

  describe '.read' do
    it 'reads every field of a results file' do
      file = File.join(fixtures, 'results/HTMLParser/html5lib-tests-tokenizer-tokenizer-test1-test.json')

      expect(described_class.read(file)).to have_attributes(
        area:              'HTML',
        expected_failures: 10,
        name:              'html5lib-tests tokenizer',
        package:           'HTMLParser',
        passing:           5000,
        path:              'tokenizer/test1.test',
        revision:          'c5495c539ca8a79c3c5107f5f14010bcff9a35d5',
        suite:             'html5lib-tests',
        total:             5010,
        upstream_total:    5010
      )
    end

    it 'reads the errors, skips, and errata a ConformanceRunner result adds' do
      result = described_class.read(File.join(fixtures, 'ported/setters-a.json'))

      expect(result).to have_attributes(
        errata: 1, errors: 2, skipped: 5, skip_reasons: { 'needs a test server' => 1, 'needs scripting' => 4 }
      )
    end

    it 'reads a result without them as having none' do
      file = File.join(fixtures, 'results/HTMLParser/html5lib-tests-tokenizer-tokenizer-test1-test.json')

      expect(described_class.read(file)).to have_attributes(errata: 0, errors: 0, skipped: 0, skip_reasons: {})
    end

    it 'rejects skip reasons that do not add up to the skips' do
      path = File.join(fixtures, 'invalid/skip-reasons-mismatch.json')

      expect { described_class.read(path) }.to raise_error(Conformance::InvalidResult, /skipReasons/)
    end

    it 'rejects more errors than tests that did not pass' do
      path = File.join(fixtures, 'invalid/errors-over-failing.json')

      expect { described_class.read(path) }.to raise_error(Conformance::InvalidResult, /errors/)
    end

    it 'reads the spec a result names, and writes it back' do
      result = described_class.read(File.join(fixtures, 'spec/setters-a.json'))

      expect([result.spec, result.to_data['spec']]).to eq(%w[url url])
    end

    it 'reads a result without a spec as naming none, and writes none back' do
      result = described_class.read(File.join(fixtures, 'ported/setters-a.json'))

      expect([result.spec, result.to_data.key?('spec')]).to eq([nil, false])
    end

    it 'writes the added fields back only when they are not zero' do
      plain = described_class.read(File.join(fixtures, 'results/HTMLParser/wpt-tree-construction.json'))

      expect(plain.to_data.keys).not_to include('errata', 'errors', 'skipReasons', 'skipped')
    end

    it 'writes the added fields that are not zero' do
      ported = described_class.read(File.join(fixtures, 'ported/setters-b.json'))

      expect(ported.to_data.slice('errata', 'errors', 'skipReasons', 'skipped'))
        .to eq('skipReasons' => { 'needs scripting' => 2 }, 'skipped' => 2)
    end

    it 'reads a result without an upstream total as covering an unknown share of its suite' do
      file = File.join(fixtures, 'results/HTMLParser/wpt-tree-construction.json')

      expect(described_class.read(file).upstream_total).to be_nil
    end

    it 'rejects an upstream total below the tests that ran' do
      path = File.join(fixtures, 'invalid/upstream-under-total.json')

      expect { described_class.read(path) }.to raise_error(Conformance::InvalidResult, /upstreamTotal.*total/)
    end

    it 'rejects a file with a missing field' do
      path = File.join(fixtures, 'invalid/missing-total.json')

      expect { described_class.read(path) }.to raise_error(Conformance::InvalidResult, /missing-total.json.*total/)
    end

    it 'rejects a count that is not an integer' do
      path = File.join(fixtures, 'invalid/count-as-text.json')

      expect { described_class.read(path) }.to raise_error(Conformance::InvalidResult, /passing/)
    end

    it 'rejects more passing tests than there are tests' do
      path = File.join(fixtures, 'invalid/passing-over-total.json')

      expect { described_class.read(path) }.to raise_error(Conformance::InvalidResult, /passing.*total/)
    end

    it 'reads an upstream file that is not run yet: no tests ran, and its upstream total says how many it has' do
      result = described_class.read(File.join(fixtures, 'unrun/not-run-yet.json'))

      expect([result.total, result.upstream_total]).to eq([0, 15])
    end

    it 'rejects a result without tests, which means the suite was not found' do
      path = File.join(fixtures, 'invalid/no-tests.json')

      expect { described_class.read(path) }.to raise_error(Conformance::InvalidResult, /total/)
    end
  end
end
