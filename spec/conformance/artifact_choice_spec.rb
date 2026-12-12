# frozen_string_literal: true

require 'json'
require_relative '../../script/lib/conformance/artifact_choice'

RSpec.describe Conformance::ArtifactChoice do
  let(:fixtures) { File.expand_path('../fixtures/conformance/artifacts', __dir__) }
  let(:artifacts) { JSON.parse(File.read(File.join(fixtures, 'conformance-Alpha.json'))).fetch('artifacts') }
  let(:runs) { JSON.parse(File.read(File.join(fixtures, 'runs.json'))).to_h { [it.fetch('id'), it] } }

  def source(artifacts)
    described_class.new(artifacts:, package: 'Alpha') { runs.fetch(it) }.source
  end

  it 'takes the newest artifact a successful run of CI on main uploaded after a push' do
    expect(source(artifacts)).to eq(
      Conformance::ResultSource.new(commit: '3333333333333333333333333333333333333333', package: 'Alpha',
                                    retested: false, run: 3)
    )
  end

  it 'takes one the Conformance workflow uploaded from main' do
    expect(source(artifacts.select { it.fetch('id') == 101 }).run).to eq(1)
  end

  it 'skips an expired artifact' do
    expect(source(artifacts.select { it.fetch('id') == 102 })).to be_nil
  end

  it 'is nil without an artifact' do
    expect(source([])).to be_nil
  end

  it 'looks up only the runs it needs' do
    looked_up = []
    described_class.new(artifacts:, package: 'Alpha') { runs.fetch(looked_up.push(it).last) }.source
    expect(looked_up).to eq([5, 4, 3])
  end
end
