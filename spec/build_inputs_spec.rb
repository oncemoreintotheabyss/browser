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
end
