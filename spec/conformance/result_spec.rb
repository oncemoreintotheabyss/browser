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
