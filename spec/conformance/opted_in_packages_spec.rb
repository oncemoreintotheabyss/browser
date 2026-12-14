# frozen_string_literal: true

require_relative '../../script/lib/conformance/opted_in_packages'

RSpec.describe Conformance::OptedInPackages do
  let(:root) { File.expand_path('../fixtures/conformance/repo', __dir__) }

  it 'lists the packages whose tests import ConformanceRunner and build a Ratchet, at any depth' do
    expect(described_class.new(root:).names).to eq(%w[Alpha Delta])
  end

  it 'leaves out a package whose library alone uses ConformanceRunner, and ConformanceRunner itself' do
    expect(described_class.new(root:).names).not_to include('ConformanceRunner', 'Epsilon')
  end

  it 'leaves out a package whose tests import ConformanceRunner but build no Ratchet' do
    expect(described_class.new(root:).names).not_to include('Zeta')
  end

  it 'leaves out a package with only a copy of the retired ConformanceResult template' do
    expect(described_class.new(root:).names).not_to include('Gamma')
  end

  it 'gives the folder in each package where its tests write their results' do
    expect(described_class.new(root:).results_folders).to eq(
      %w[Alpha Delta].map { File.join(root, "Packages/#{it}/.build/conformance") }
    )
  end
end
