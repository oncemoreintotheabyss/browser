# frozen_string_literal: true

require_relative '../../script/lib/conformance/opted_in_packages'

RSpec.describe Conformance::OptedInPackages do
  let(:root) { File.expand_path('../fixtures/conformance/repo', __dir__) }

  it 'lists the packages whose tests have a ConformanceResult.swift, at any depth, or that use ConformanceRunner' do
    expect(described_class.new(root:).names).to eq(%w[Alpha Delta Gamma])
  end

  it 'gives the folder in each package where its tests write their results' do
    expect(described_class.new(root:).results_folders).to eq(
      %w[Alpha Delta Gamma].map { File.join(root, "Packages/#{it}/.build/conformance") }
    )
  end
end
