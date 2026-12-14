# frozen_string_literal: true

require_relative '../script/lib/build_inputs'

RSpec.describe BuildInputs do
  describe '.every_build?' do
    it 'is true for the repo-level files that package and app jobs read', :aggregate_failures do
      %w[
        .github/workflows/ci.yml .swiftlint.yml Brewfile
        script/affected-packages script/cibuild script/each-package script/ensure-bootstrapped script/fetch-suite
        script/lib/package_graph.rb
      ].each { expect(described_class.every_build?(it)).to be(true), it }
    end

    it 'is false for repo tooling that no package or app job reads', :aggregate_failures do
      %w[
        Gemfile Gemfile.lock .rubocop.yml .mdl_style.rb .ruby-version .github/workflows/conformance.yml
        script/conformance script/lib/conformance/report.rb script/lint-repo spec/conformance/report_spec.rb
        Templates/Package/Package.swift.erb docs/SYSTEM.md README.md
      ].each { expect(described_class.every_build?(it)).to be(false), it }
    end
  end

  describe '.package_build_input?' do
    it 'is true for what a package build reads, Markdown fixtures included', :aggregate_failures do
      %w[
        Packages/Fetch/Package.swift Packages/Fetch/Sources/Fetch/Fetcher.swift Packages/Fetch/script/test
        Packages/Fetch/Tests/ExpectedFailures/wpt/fetch.txt Packages/HTTPCache/Tests/Fixtures/cache-tests/SOURCE.md
        Packages/TextEncoding/Sources/TextEncoding/Notes.md
      ].each { expect(described_class.package_build_input?(it)).to be(true), it }
    end

    it 'is false for a package\'s Markdown docs, which the repo lint job checks', :aggregate_failures do
      %w[
        Packages/Fetch/AGENT.md Packages/Fetch/CHANGELOG.md Packages/Fetch/README.md
        Packages/Fetch/changelog/unreleased/20261214T000000Z-added-a-thing.md Packages/Fetch/decisions/a-choice.md
      ].each { expect(described_class.package_build_input?(it)).to be(false), it }
    end
  end
end
