# frozen_string_literal: true

require_relative '../../../script/lib/conformance/site/suite_sources'

RSpec.describe Conformance::Site::SuiteSources do
  let(:root) { File.expand_path('../../fixtures/conformance-site/repo', __dir__) }
  let(:sources) { described_class.new(root:) }

  it 'links to a file at a commit, from the bootstrap scripts’ fetch-suite calls' do
    link = sources.link(suite: 'wpt', revision: 'abc1234', path: 'fetch/api/one.any.js')

    expect(link).to eq('https://github.com/web-platform-tests/wpt/blob/abc1234/fetch/api/one.any.js')
  end

  it 'links to the whole suite at a commit' do
    expect(sources.suite_link(suite: 'test262', revision: 'abc1234'))
      .to eq('https://github.com/tc39/test262/tree/abc1234')
  end

  it 'ignores commented-out calls' do
    expect(sources.suite_link(suite: 'ignored', revision: 'abc1234')).to be_nil
  end

  it 'links nothing for a suite it does not know' do
    expect(sources.link(suite: 'ucd', revision: '17.0.0', path: 'LineBreakTest.txt')).to be_nil
  end
end
