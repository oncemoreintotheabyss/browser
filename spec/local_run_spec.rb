# frozen_string_literal: true

require 'fileutils'
require 'tmpdir'
require_relative '../script/lib/local_run'

RSpec.describe LocalRun do
  describe '.slots' do
    it 'is two when this Mac does not say' do
      expect(described_class.slots(environment: {})).to eq(2)
    end

    it 'is what LOCAL_RUN_SLOTS says' do
      expect(described_class.slots(environment: { 'LOCAL_RUN_SLOTS' => '3' })).to eq(3)
    end
  end

  describe '.description' do
    it 'says what passed, with the Xcode it built with' do
      description = described_class.description(
        xcode: 'Xcode 27.2 (27C5050)', packages: %w[Fetch Style], apps: %w[Browser], failures: []
      )

      expect(description).to eq('Xcode 27.2 (27C5050): 2 packages and 1 app passed')
    end

    it 'names what failed' do
      description = described_class.description(
        xcode: 'Xcode 27.2 (27C5050)', packages: %w[Fetch Style URLPattern], apps: [], failures: %w[Fetch Style]
      )

      expect(description).to eq('Xcode 27.2 (27C5050): failed in Fetch, Style')
    end

    it 'says when nothing needed testing' do
      description = described_class.description(xcode: 'Xcode 27.2 (27C5050)', packages: [], apps: [], failures: [])

      expect(description).to eq('Xcode 27.2 (27C5050): nothing affected')
    end

    it 'names the main it merged the branch with' do
      description = described_class.description(
        xcode: 'Xcode 27.2 (27C5050)', packages: %w[Fetch], apps: [], failures: [], merged_with: 'abc1234'
      )

      expect(description).to eq('Xcode 27.2 (27C5050): 1 package and 0 apps passed, merged with main abc1234')
    end

    it 'fits in a commit status, which holds 140 characters' do
      failures = Array.new(30) { "Package#{it}" }
      description = described_class.description(xcode: 'Xcode 27.2 (27C5050)', packages: failures, apps: [], failures:)

      expect(description.length).to be <= 140
    end
  end

  describe '.merged_checkout' do
    let(:directory) { Dir.mktmpdir }
    let(:repository) { File.join(directory, 'repository') }
    let(:checkout) { File.join(directory, 'checkout') }

    def git(*) = described_class.capture('git', *, directory: repository).chomp

    def commit(file, text)
      File.write(File.join(repository, file), text)
      git('add', '.')
      git('commit', '--quiet', '-m', "Write #{file}")
      git('rev-parse', 'HEAD')
    end

    before do
      FileUtils.mkdir_p(repository)
      git('init', '--quiet', '--initial-branch', 'main')
      git('config', 'user.email', 'test@example.com')
      git('config', 'user.name', 'Test')
      commit('shared.txt', "one\n")
    end

    after { FileUtils.remove_entry(directory) }

    def branch_and_main(branch_file, main_file)
      git('checkout', '--quiet', '-b', 'branch')
      branch = commit(branch_file, "branch\n")
      git('checkout', '--quiet', 'main')
      [branch, commit(main_file, "main\n")]
    end

    context 'when main moved on and the branch merges cleanly' do
      let!(:shas) { branch_and_main('branch.txt', 'main.txt') }
      let!(:result) { described_class.merged_checkout(checkout, sha: shas[0], main: shas[1], directory: repository) }

      it 'checks out the merge' do
        expect(Dir.children(result)).to include('branch.txt', 'main.txt')
      end

      it 'leaves the branch alone' do
        expect(git('rev-parse', 'branch')).to eq(shas[0])
      end
    end

    it 'reuses the checkout the next time' do
      main = git('rev-parse', 'HEAD')
      described_class.merged_checkout(checkout, sha: main, main:, directory: repository)
      File.write(File.join(checkout, 'kept.txt'), 'a build product')

      described_class.merged_checkout(checkout, sha: main, main:, directory: repository)

      expect(Dir.children(checkout)).to include('kept.txt')
    end

    it 'says when the branch does not merge cleanly' do
      branch, main = branch_and_main('shared.txt', 'shared.txt')

      expect(described_class.merged_checkout(checkout, sha: branch, main:, directory: repository)).to be_nil
    end
  end

  describe '.remove_embedded_bundles' do
    let(:directory) { Dir.mktmpdir }
    let(:products) { File.join(directory, 'Packages/Intl/.build/out/Products/Debug') }
    let(:embedded) { File.join(products, 'IntlTests.xctest/Contents/Resources/Intl_Intl.bundle') }
    let(:built) { File.join(products, 'Intl_Intl.bundle') }

    before do
      [embedded, built].each { FileUtils.mkdir_p(it) }
      described_class.remove_embedded_bundles(directory:)
    end

    after { FileUtils.remove_entry(directory) }

    it 'removes the copy of a resource bundle inside a test bundle' do
      expect(File.exist?(embedded)).to be(false)
    end

    it 'keeps the resource bundle the build made' do
      expect(File.exist?(built)).to be(true)
    end
  end

  describe '.holding_a_slot' do
    let(:paths) { Array.new(2) { File.join(directory, "local-run-#{it}.lock") } }
    let(:directory) { Dir.mktmpdir }

    let(:run_aside) { Thread.new { described_class.holding_a_slot(paths, wait: 0.01) { :ran } } }

    after { FileUtils.remove_entry(directory) }

    it 'lets two runs hold a slot at once' do
      inner = described_class.holding_a_slot(paths, wait: 0.01) do
        described_class.holding_a_slot(paths, wait: 0.01) { :ran }
      end

      expect(inner).to eq(:ran)
    end

    it 'makes a third run wait while two hold the slots' do
      third = described_class.holding_a_slot(paths, wait: 0.01) do
        described_class.holding_a_slot(paths, wait: 0.01) { run_aside.join(0.2).tap { run_aside.kill } }
      end

      expect(third).to be_nil
    end

    it 'says which slot it holds' do
      slots = described_class.holding_a_slot(paths, wait: 0.01) do |outer|
        described_class.holding_a_slot(paths, wait: 0.01) { |inner| [outer, inner] }
      end

      expect(slots).to eq([0, 1])
    end

    it 'frees its slot when it finishes' do
      2.times { described_class.holding_a_slot(paths, wait: 0.01) { :ran } }

      expect(run_aside.join(1)&.value).to eq(:ran)
    end

    it 'says once that it is waiting while every slot is held' do
      expect do
        described_class.holding_a_slot(paths, wait: 0.01) do
          described_class.holding_a_slot(paths, wait: 0.01) { run_aside.join(0.1) }
        end
        run_aside.join(1)
      end.to output("Waiting: all 2 build slots are busy with other builds on this Mac.\n").to_stdout
    end
  end

  describe '.within_slot' do
    let(:paths) { Array.new(2) { File.join(directory, "local-run-#{it}.lock") } }
    let(:directory) { Dir.mktmpdir }

    after do
      FileUtils.remove_entry(directory)
      ENV.delete('LOCAL_RUN_SLOT')
    end

    it 'tells the commands it starts which slot it holds' do
      slot = described_class.within_slot(paths) { ENV.fetch('LOCAL_RUN_SLOT', nil) }

      expect(slot).to eq('0')
    end

    it 'runs in the slot of the run that started it, without taking another' do
      ENV['LOCAL_RUN_SLOT'] = '1'
      nested = described_class.holding_a_slot(paths, wait: 0.01) do
        described_class.holding_a_slot(paths, wait: 0.01) { described_class.within_slot(paths) { it } }
      end

      expect(nested).to eq(1)
    end
  end
end
