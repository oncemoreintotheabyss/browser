# frozen_string_literal: true

require_relative '../../script/lib/conformance/data_file'
require_relative '../../script/lib/conformance/summary'

RSpec.describe Conformance::DataFile do
  let(:fixtures) { File.expand_path('../fixtures/conformance', __dir__) }

  it 'writes every result, in the shape packages write results' do
    summary = Conformance::Summary.load([File.join(fixtures, 'results')])

    expect(described_class.new(summary).to_s).to eq(File.read(File.join(fixtures, 'conformance.json')))
  end
end
