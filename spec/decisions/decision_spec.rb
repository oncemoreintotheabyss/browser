# frozen_string_literal: true

require 'tmpdir'
require_relative '../../script/lib/decisions/decision'

RSpec.describe Decisions::Decision do
  describe '.add' do
    it 'writes the title as a heading to a file named by its words', :aggregate_failures do
      Dir.mktmpdir do |directory|
        path = described_class.add(directory:, title: 'fetch() answers through a completion')

        expect(File.basename(path)).to eq('fetch-answers-through-a-completion.md')
        expect(File.read(path)).to eq("# fetch() answers through a completion\n")
      end
    end

    it 'makes the folder when the package has no decisions yet' do
      Dir.mktmpdir do |root|
        path = described_class.add(directory: File.join(root, 'decisions'), title: 'First one')

        expect(File.exist?(path)).to be(true)
      end
    end

    it 'keeps one heading marker when the title already has one' do
      Dir.mktmpdir do |directory|
        path = described_class.add(directory:, title: '# Already a heading')

        expect(File.read(path)).to eq("# Already a heading\n")
      end
    end

    it 'refuses a title whose file exists, so a decision is edited in place' do
      Dir.mktmpdir do |directory|
        described_class.add(directory:, title: 'Same title')

        expect { described_class.add(directory:, title: 'Same title') }
          .to raise_error(Decisions::InvalidDecision, /already exists/)
      end
    end

    it 'refuses an empty title' do
      Dir.mktmpdir do |directory|
        expect { described_class.add(directory:, title: '  ') }.to raise_error(Decisions::InvalidDecision)
      end
    end

    it 'refuses a title that spans more than one line' do
      Dir.mktmpdir do |directory|
        expect { described_class.add(directory:, title: "One\nTwo") }.to raise_error(Decisions::InvalidDecision)
      end
    end

    it 'refuses a title with no letters or digits' do
      Dir.mktmpdir do |directory|
        expect { described_class.add(directory:, title: '???') }.to raise_error(Decisions::InvalidDecision)
      end
    end
  end

  describe '.slug' do
    it 'keeps the first ten words of the title' do
      title = 'A server 401 is answered in httpNetworkOrCacheFetch as the standard says, with credentials'

      expect(described_class.slug(title)).to eq('a-server-401-is-answered-in-httpnetworkorcachefetch-as-the-standard')
    end
  end

  describe '.problems' do
    it 'accepts a file that starts with its one heading and ends with a newline' do
      expect(described_class.problems("# Chosen\n\nWhy, and what was rejected.\n")).to be_empty
    end

    it 'wants the first line to be the heading' do
      expect(described_class.problems("Chosen\n")).to include('starts with a "# " heading')
    end

    it 'wants only one top-level heading' do
      expect(described_class.problems("# One\n\n# Two\n")).to include('has one "# " heading')
    end

    it 'wants a trailing newline' do
      expect(described_class.problems('# Chosen')).to include('ends with a newline')
    end
  end
end
