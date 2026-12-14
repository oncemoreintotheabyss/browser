# frozen_string_literal: true

module Conformance
  # The packages that report conformance results: those whose tests import
  # ConformanceRunner and build a Ratchet, which writes the results for them. A
  # package whose library alone uses ConformanceRunner (an adapter, as in
  # WPTSubtests) reports nothing, nor does one whose tests only check the
  # runner's case results (as WPTTestharness's do), nor ConformanceRunner itself.
  # Finding them this way keeps the list out of any shared manifest.
  class OptedInPackages
    def initialize(root:)
      @root = root
    end

    def names
      packages = Dir.glob('Packages/*/Package.swift', base: @root).map { File.basename(File.dirname(it)) }
      packages.select { uses_runner?(it) }.sort
    end

    # The folder each package's tests write their results to.
    def results_folders = names.map { File.join(@root, 'Packages', it, '.build', 'conformance') }

    private

    # Whether the package's tests have the line `import ConformanceRunner` and
    # build a `Ratchet`, in the same file or in different ones.
    def uses_runner?(package)
      return false if package == 'ConformanceRunner'

      lines = test_lines(package)
      lines.any? { it.strip == 'import ConformanceRunner' } && lines.any? { it.include?('Ratchet(') }
    end

    def test_lines(package)
      Dir.glob("Packages/#{package}/Tests/**/*.swift", base: @root).flat_map do |file|
        File.readlines(File.join(@root, file))
      end
    end
  end
end
