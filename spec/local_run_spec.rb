# frozen_string_literal: true

require 'fileutils'
require 'tmpdir'
require_relative '../script/lib/local_run'

RSpec.describe LocalRun do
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

    it 'fits in a commit status, which holds 140 characters' do
      failures = Array.new(30) { "Package#{it}" }
      description = described_class.description(xcode: 'Xcode 27.2 (27C5050)', packages: failures, apps: [], failures:)

      expect(description.length).to be <= 140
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

    it 'frees its slot when it finishes' do
      2.times { described_class.holding_a_slot(paths, wait: 0.01) { :ran } }

      expect(run_aside.join(1)&.value).to eq(:ran)
    end
  end
end
