# frozen_string_literal: true

require_relative '../script/lib/package_graph'

RSpec.describe PackageGraph do
  let(:graph) { described_class.new(root: File.expand_path('fixtures/package_graph', __dir__)) }

  it 'lists the packages in Packages/' do
    expect(graph.packages).to eq(%w[Alpha Beta Delta Gamma])
  end

  it 'adds every package that depends on the given ones, directly or not' do
    expect(graph.with_dependents(%w[Alpha]).sort).to eq(%w[Alpha Beta Gamma])
  end

  it 'adds nothing to a package nothing depends on' do
    expect(graph.with_dependents(%w[Delta])).to eq(%w[Delta])
  end

  it 'is empty for no packages' do
    expect(graph.with_dependents([])).to be_empty
  end
end
