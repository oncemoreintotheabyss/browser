# frozen_string_literal: true

require 'tmpdir'
require_relative '../../script/lib/changelog/entry'

RSpec.describe Changelog::Entry do
  let(:fixtures) { File.expand_path('../fixtures/changelog', __dir__) }
  let(:time) { Time.utc(2026, 12, 4, 15, 30, 0) }

  describe '.add' do
    it 'writes one list item to a file named by time and words', :aggregate_failures do
      Dir.mktmpdir do |directory|
        path = described_class.add(directory:, text: 'Collect changelog entries from fragments.', time:)

        expect(File.basename(path)).to eq('20261204T153000Z-collect-changelog-entries-from-fragments.md')
        expect(File.read(path)).to eq("- Collect changelog entries from fragments.\n")
      end
    end

    it 'keeps a list marker the text already has' do
      Dir.mktmpdir do |directory|
        path = described_class.add(directory:, text: '- Already a list item.', time:)

        expect(File.read(path)).to eq("- Already a list item.\n")
      end
    end

    it 'does not overwrite an entry written in the same second with the same words' do
      Dir.mktmpdir do |directory|
        first = described_class.add(directory:, text: 'Same words.', time:)
        second = described_class.add(directory:, text: 'Same words.', time:)

        expect([File.basename(first), File.basename(second)])
          .to eq(['20261204T153000Z-same-words.md', '20261204T153000Z-same-words-2.md'])
      end
    end

    it 'refuses text that spans more than one line' do
      Dir.mktmpdir do |directory|
        expect { described_class.add(directory:, text: "One.\nTwo.", time:) }
          .to raise_error(Changelog::InvalidEntry, /one line/)
      end
    end

    it 'refuses empty text' do
      Dir.mktmpdir do |directory|
        expect { described_class.add(directory:, text: '  ', time:) }.to raise_error(Changelog::InvalidEntry, /empty/)
      end
    end
  end

  describe '.read' do
    it 'reads a fragment as its list item' do
      path = File.join(fixtures, 'before/changelog/unreleased/20261204T120000Z-newer-entry.md')

      expect(described_class.read(path)).to eq('- A newer entry.')
    end

    it 'refuses a fragment with more than one line' do
      expect { described_class.read(File.join(fixtures, 'invalid/changelog/unreleased/two-lines.md')) }
        .to raise_error(Changelog::InvalidEntry, /one line/)
    end

    it 'refuses a fragment that is not a list item' do
      expect { described_class.read(File.join(fixtures, 'invalid/changelog/unreleased/no-bullet.md')) }
        .to raise_error(Changelog::InvalidEntry, /list item/)
    end
  end
end
