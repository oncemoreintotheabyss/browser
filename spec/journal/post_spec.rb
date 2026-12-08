# frozen_string_literal: true

require 'tmpdir'
require_relative '../../script/lib/journal/post'

RSpec.describe Journal::Post do
  let(:time) { Time.utc(2026, 12, 8, 6, 15, 0) }

  describe '.add' do
    it 'writes the title as a heading to a file named by time and words', :aggregate_failures do
      Dir.mktmpdir do |directory|
        path = described_class.add(directory:, title: 'The merge queue is gone', time:)

        expect(File.basename(path)).to eq('20261208T061500Z-the-merge-queue-is-gone.md')
        expect(File.read(path)).to eq("# The merge queue is gone\n")
      end
    end

    it 'keeps one heading marker when the title already has one' do
      Dir.mktmpdir do |directory|
        path = described_class.add(directory:, title: '# Already a heading', time:)

        expect(File.read(path)).to eq("# Already a heading\n")
      end
    end

    it 'does not overwrite a post written in the same second with the same title' do
      Dir.mktmpdir do |directory|
        first = described_class.add(directory:, title: 'Same title', time:)
        second = described_class.add(directory:, title: 'Same title', time:)

        expect([File.basename(first), File.basename(second)])
          .to eq(['20261208T061500Z-same-title.md', '20261208T061500Z-same-title-2.md'])
      end
    end

    it 'refuses an empty title' do
      Dir.mktmpdir do |directory|
        expect { described_class.add(directory:, title: '  ', time:) }.to raise_error(Journal::InvalidPost)
      end
    end

    it 'refuses a title that spans more than one line' do
      Dir.mktmpdir do |directory|
        expect { described_class.add(directory:, title: "One\nTwo", time:) }.to raise_error(Journal::InvalidPost)
      end
    end
  end

  describe '.slug' do
    it 'keeps the first eight words of the title' do
      expect(described_class.slug('Layout: positioning, whole paragraphs, and list markers in one go today'))
        .to eq('layout-positioning-whole-paragraphs-and-list-markers-in')
    end
  end
end
