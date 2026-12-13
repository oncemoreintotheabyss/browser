# frozen_string_literal: true

module Conformance
  # The packages that report conformance results: those whose tests have a
  # copy of Templates/Conformance/ConformanceResult.swift, and those whose
  # tests import ConformanceRunner, which writes the results for them. A
  # package whose library alone uses ConformanceRunner (an adapter, as in
  # WPTSubtests) reports nothing, and neither does ConformanceRunner itself.
  # Finding them this way keeps the list out of any shared manifest.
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
      Dir.glob("Packages/#{package}/Tests/**/ConformanceResult.swift", base: @root).any? || uses_runner?(package)
    end

    # Whether a Swift file of the package's tests has the line `import ConformanceRunner`.
    def uses_runner?(package)
      return false if package == 'ConformanceRunner'

      Dir.glob("Packages/#{package}/Tests/**/*.swift", base: @root).any? do |file|
        File.foreach(File.join(@root, file)).any? { it.strip == 'import ConformanceRunner' }
      end
    end
  end
end
