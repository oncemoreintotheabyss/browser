# frozen_string_literal: true

require_relative '../../script/lib/conformance/data_file'
require_relative '../../script/lib/conformance/summary'

RSpec.describe Conformance::DataFile do
  let(:fixtures) { File.expand_path('../fixtures/conformance', __dir__) }
  let(:data_file) { described_class.new(File.join(fixtures, 'conformance.json')) }

  describe '#history' do
    it 'reads the history' do
      expect(data_file.history.entries.map { [it.date, it.commit, it.passing, it.total] })
        .to eq([['2026-12-03', 'abc1234', 11_813, 11_850], ['2026-11-26', '0123abc', 11_000, 11_850]])
    end

    it 'is empty when there is no file yet' do
      expect(described_class.new(File.join(fixtures, 'missing.json')).history.entries).to be_empty
    end
  end

  describe '#generate' do
    it 'writes the history and every result, in the shape packages write results' do
      summary = Conformance::Summary.load([File.join(fixtures, 'results')])

      expect(data_file.generate(history: data_file.history, summary:))
        .to eq(File.read(File.join(fixtures, 'conformance.json')))
    end
  end
end
