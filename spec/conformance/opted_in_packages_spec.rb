# frozen_string_literal: true

require_relative '../../script/lib/conformance/opted_in_packages'

RSpec.describe Conformance::OptedInPackages do
  let(:root) { File.expand_path('../fixtures/conformance/repo', __dir__) }

  it 'lists the packages whose tests have a ConformanceResult.swift, at any depth' do
    expect(described_class.new(root:).names).to eq(%w[Alpha Gamma])
  end

  it 'gives the folder in each package where its tests write their results' do
    expect(described_class.new(root:).results_folders).to eq(
      [File.join(root, 'Packages/Alpha/.build/conformance'), File.join(root, 'Packages/Gamma/.build/conformance')]
    )
  end
end
