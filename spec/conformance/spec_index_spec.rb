# frozen_string_literal: true

require_relative '../../script/lib/conformance/spec_index'

RSpec.describe Conformance::SpecIndex do
  let(:index) { described_class.read(File.expand_path('../fixtures/conformance/browser-specs/index.json', __dir__)) }

  it 'names a spec by where it is published and its latest status' do
    expect(index.badge('url')).to eq('WHATWG Living Standard')
  end

  it 'prefers the published status to the draft one' do
    expect(index.badge('css-color-4')).to eq('W3C Candidate Recommendation Draft')
  end

  it 'marks a spec that is not a standard yet as pending' do
    expect(index.badge('css-conditional-values-1')).to eq('W3C Unofficial Proposal Draft (pending)')
  end

  it 'leaves a spec it does not know without a badge' do
    expect(index.badge('not-a-spec')).to be_nil
  end

  it 'links a spec to its page' do
    expect(index.link('url')).to eq('[url](https://url.spec.whatwg.org/)')
  end

  it 'knows nothing when it has no index' do
    expect(described_class.new([]).badge('url')).to be_nil
  end
end
