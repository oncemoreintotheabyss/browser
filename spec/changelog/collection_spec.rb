# frozen_string_literal: true

require 'fileutils'
require 'tmpdir'
require_relative '../../script/lib/changelog/collection'

RSpec.describe Changelog::Collection do
  let(:fixtures) { File.expand_path('../fixtures/changelog', __dir__) }

  def with_copy_of_before
    Dir.mktmpdir do |directory|
      FileUtils.cp_r(File.join(fixtures, 'before/.'), directory)
      yield directory
    end
  end

  describe '#entries' do
    it 'lists pending entries newest first' do
      collection = described_class.new(File.join(fixtures, 'before'))

      expect(collection.entries).to eq(['- A newer entry.', '- An older entry.'])
    end

    it 'has no entries where there is no fragment folder' do
      expect(described_class.new(fixtures).entries).to eq([])
    end

    it 'refuses a malformed fragment' do
      expect { described_class.new(File.join(fixtures, 'invalid')).entries }.to raise_error(Changelog::InvalidEntry)
    end
  end

  describe '#collect' do
    it 'puts pending entries atop Unreleased, newest first, and deletes their fragments', :aggregate_failures do
      with_copy_of_before do |directory|
        described_class.new(directory).collect

        expect(File.read(File.join(directory, 'CHANGELOG.md'))).to eq(File.read(File.join(fixtures, 'after.md')))
        expect(Dir.children(File.join(directory, 'changelog/unreleased'))).to eq([])
      end
    end

    it 'leaves the changelog alone when nothing is pending' do
      with_copy_of_before do |directory|
        FileUtils.rm(Dir.glob(File.join(directory, 'changelog/unreleased/*.md')))

        expect { described_class.new(directory).collect }
          .not_to(change { File.read(File.join(directory, 'CHANGELOG.md')) })
      end
    end

    it 'refuses a changelog with no Unreleased section' do
      with_copy_of_before do |directory|
        File.write(File.join(directory, 'CHANGELOG.md'), "# Changelog\n")

        expect { described_class.new(directory).collect }.to raise_error(Changelog::InvalidEntry, /Unreleased/)
      end
    end
  end
end
