# frozen_string_literal: true

require_relative '../../script/lib/changelog/repo'

RSpec.describe Changelog::Repo do
  let(:root) { File.expand_path('../fixtures/changelog/repo', __dir__) }
  let(:repo) { described_class.new(root) }

  describe '#directories' do
    it 'lists the root and every package with a changelog' do
      expect(repo.directories).to eq([root, File.join(root, 'Packages', 'Alpha')])
    end
  end

  describe '#directory_for' do
    it 'is the package whose folder you are in, at any depth' do
      expect(repo.directory_for(File.join(root, 'Packages', 'Alpha', 'Sources')))
        .to eq(File.join(root, 'Packages', 'Alpha'))
    end

    it 'is the root anywhere else' do
      expect(repo.directory_for(File.join(root, 'Apps', 'Browser'))).to eq(root)
    end
  end

  describe '#package' do
    it 'is the folder of a package by name' do
      expect(repo.package('Alpha')).to eq(File.join(root, 'Packages', 'Alpha'))
    end
  end

  describe '#name' do
    it 'calls the root the repo' do
      expect(repo.name(root)).to eq('repo')
    end

    it 'calls a package by its name' do
      expect(repo.name(File.join(root, 'Packages', 'Alpha'))).to eq('Alpha')
    end
  end
end
