# frozen_string_literal: true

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
end
