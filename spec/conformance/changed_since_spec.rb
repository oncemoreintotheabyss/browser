# frozen_string_literal: true

require 'fileutils'
require 'open3'
require 'tmpdir'
require_relative '../../script/lib/conformance/changed_since'
require_relative '../../script/lib/package_graph'

RSpec.describe Conformance::ChangedSince do
  let(:root) { Dir.mktmpdir }
  let(:changed_since) { described_class.new(graph: PackageGraph.new(root:), root:) }

  def git(*arguments)
    output, status = Open3.capture2('git', '-c', 'user.name=Spec', '-c', 'user.email=spec@example.com', *arguments,
                                    chdir: root)
    raise "git #{arguments.join(' ')} failed" unless status.success?

    output.strip
  end

  def commit(path)
    File.write(File.join(root, path), "#{path}\n", mode: 'a')
    git('add', '.')
    git('commit', '--quiet', '--message', "Change #{path}")
    git('rev-parse', 'HEAD')
  end

  before do
    FileUtils.cp_r(File.join(File.expand_path('../fixtures/package_graph', __dir__), 'Packages'), root)
    FileUtils.rm_rf(Dir.glob(File.join(root, 'Packages', '*', '.build')))
    git('init', '--quiet')
  end

  after { FileUtils.remove_entry(root) }

  it 'has a package changed when it changed after the commit' do
    tested = commit('README.md')
    commit('Packages/Alpha/README.md')
    expect(changed_since.changed?('Alpha', commit: tested)).to be(true)
  end

  it 'has a package changed when a package it depends on changed' do
    tested = commit('README.md')
    commit('Packages/Alpha/README.md')
    expect(changed_since.changed?('Gamma', commit: tested)).to be(true)
  end

  it 'has a package unchanged when only others changed' do
    tested = commit('README.md')
    commit('Packages/Alpha/README.md')
    expect(changed_since.changed?('Delta', commit: tested)).to be(false)
  end

  it 'has every package changed when a file every build reads changed' do
    tested = commit('README.md')
    commit('Brewfile')
    expect(changed_since.changed?('Delta', commit: tested)).to be(true)
  end

  it 'has a package changed since a commit that is not in the history' do
    commit('README.md')
    expect(changed_since.changed?('Delta', commit: '0' * 40)).to be(true)
  end
end
