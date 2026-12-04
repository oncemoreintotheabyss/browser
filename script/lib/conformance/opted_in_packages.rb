# frozen_string_literal: true

module Conformance
  # The packages that report conformance results: those whose tests have a
  # copy of Templates/Conformance/ConformanceResult.swift. Finding them by
  # that file keeps the list out of any shared manifest.
  class OptedInPackages
    def initialize(root:)
      @root = root
    end

    def names
      packages = Dir.glob('Packages/*/Package.swift', base: @root).map { File.basename(File.dirname(it)) }
      packages.select { opted_in?(it) }.sort
    end

    # The folder each package's tests write their results to.
    def results_folders = names.map { File.join(@root, 'Packages', it, '.build', 'conformance') }

    private

    def opted_in?(package)
      Dir.glob("Packages/#{package}/Tests/**/ConformanceResult.swift", base: @root).any?
    end
  end
end
