# frozen_string_literal: true

require_relative '../result'
require_relative 'expected_failures'
require_relative 'spec'

module Conformance
  module Site
    # Every spec the results report, grouped by area, with each package's
    # expected-failure lists placed on its specs' trees.
    class Catalog
      attr_reader :specs, :unplaced

      def self.load(results_folders:, root:)
        results = results_folders.flat_map { Dir.glob(File.join(it, '**', '*.json')) }.map { Result.read(it) }
        new(results:, root:)
      end

      def initialize(results:, root:)
        @specs = {}
        @unplaced = []
        results.each { spec_for(it).add(it) }
        place_expected_failures(root)
      end

      def areas = specs.values.group_by(&:area).sort.to_h

      private

      def spec_for(result)
        @specs[result.name] ||= Spec.new(name: result.name, area: result.area, suite: result.suite,
                                         revision: result.revision)
      end

      def place_expected_failures(root)
        specs.values.flat_map(&:packages).uniq.each do |package|
          folder = File.join(root, 'Packages', package, 'Tests', 'ExpectedFailures')
          next unless Dir.exist?(folder)

          own = specs.values.select { it.packages.include?(package) }
          ExpectedFailures.new(folder:).place(own).each_key { @unplaced << "#{package}/#{it}" }
        end
      end
    end
  end
end
