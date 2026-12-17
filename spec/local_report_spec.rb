# frozen_string_literal: true

require 'fileutils'
require 'tmpdir'
require_relative '../script/lib/local_report'

RSpec.describe LocalReport do
  describe '.without_results' do
    it 'names the packages with no results file in their .build/conformance' do
      Dir.mktmpdir do |root|
        FileUtils.mkdir_p(%w[Fetch Style].map { File.join(root, 'Packages', it, '.build', 'conformance') })
        FileUtils.touch(File.join(root, 'Packages', 'Fetch', '.build', 'conformance', 'wpt-fetch.json'))

        expect(described_class.without_results(%w[Fetch Style WebURL], root:)).to eq(%w[Style WebURL])
      end
    end
  end

  describe '.sources' do
    let(:previous) do
      [
        { 'commit' => 'aaa', 'package' => 'Fetch', 'retested' => false, 'run' => 1 },
        { 'commit' => 'bbb', 'package' => 'Style', 'retested' => false, 'run' => nil },
        { 'commit' => 'ccc', 'package' => 'Gone', 'retested' => false, 'run' => 2 }
      ]
    end
    let(:sources) { described_class.sources(previous:, packages: %w[Fetch Style], tested: %w[Fetch], commit: 'ddd') }

    it 'credits the packages tested now to this commit, with no run' do
      expect(sources.first).to eq('commit' => 'ddd', 'package' => 'Fetch', 'retested' => false, 'run' => nil)
    end

    it 'keeps where the others came from' do
      expect(sources.last).to eq(previous[1])
    end

    it 'drops packages that report no more' do
      expect(sources.map { it['package'] }).to eq(%w[Fetch Style])
    end

    it 'credits a package with no earlier source to this commit' do
      sources = described_class.sources(previous: [], packages: %w[WebURL], tested: [], commit: 'ddd')

      expect(sources).to eq([{ 'commit' => 'ddd', 'package' => 'WebURL', 'retested' => false, 'run' => nil }])
    end
  end

  describe '.pull_request_body' do
    let(:body) do
      sources = [
        { 'commit' => 'abcdef123', 'package' => 'Fetch', 'retested' => false, 'run' => nil },
        { 'commit' => '0123456789', 'package' => 'Style', 'retested' => true, 'run' => 42 }
      ]
      described_class.pull_request_body(sources, runs: 'https://example.com/runs')
    end

    it 'names the backstop for results tested on this Mac' do
      expect(body).to include('| Fetch | `script/backstop-main` | abcdef1 |')
    end

    it 'links the run for results from a workflow' do
      expect(body).to include('| Style | [the Conformance workflow, run 42](https://example.com/runs/42) | 0123456 |')
    end
  end
end
