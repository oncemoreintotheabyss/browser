# frozen_string_literal: true

require_relative '../../script/lib/conformance/summary'
require_relative '../../script/lib/conformance/text_table'

RSpec.describe Conformance::TextTable do
  let(:fixtures) { File.expand_path('../fixtures/conformance', __dir__) }

  it 'lines up one row per result, then the totals by area and overall' do
    summary = Conformance::Summary.load([File.join(fixtures, 'results')])

    expect(described_class.new(summary).to_s).to eq(File.read(File.join(fixtures, 'table.txt')))
  end
end
