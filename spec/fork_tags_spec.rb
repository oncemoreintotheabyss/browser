# frozen_string_literal: true

require_relative '../script/lib/fork_tags'

RSpec.describe ForkTags do
  def listing(name) = File.read(File.expand_path("fixtures/fork_tags/#{name}.txt", __dir__))

  let(:tags) { described_class.new(upstream: listing('upstream'), fork: listing('fork')) }

  it 'lists the upstream tags the fork lacks, each at the commit it points to' do
    expect(tags.missing).to eq(
      'v1.7.0' => '2222222222222222222222222222222222222222',
      'v1.7.1' => '3333333333333333333333333333333333333333'
    )
  end

  it 'never moves a tag the fork already has, even where upstream moved it' do
    expect(tags.missing).not_to include('v1.5.0')
  end

  it 'reads a listing of no tags as none' do
    expect(described_class.new(upstream: '', fork: '').missing).to eq({})
  end
end
