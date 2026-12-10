# frozen_string_literal: true

require_relative 'tally'

module Conformance
  module Site
    # One folder or file of an upstream suite, as a spec's tree has it. A node
    # with results is a file (or a directory a package reports as one); two
    # packages that run the same file each add a result, and they add up, as in
    # the report. Its children are the folders and files below it.
    class Node
      attr_reader :children, :failing_names, :name, :path, :results

      def initialize(name:, path:)
        @name = name
        @path = path
        @children = {}
        @failing_names = []
        @results = []
      end

      def reported? = !results.empty?

      def child(name)
        child_path = path.empty? ? name : "#{path}/#{name}"
        @children[name] ||= Node.new(name:, path: child_path)
      end

      # The node at `path` below this one, made on the way if missing.
      def descend(path) = path.split('/').reject(&:empty?).reduce(self) { |node, part| node.child(part) }

      # The paths of this node and every node below it that have results.
      def reported_paths
        own = reported? ? [path] : []
        own + children.values.flat_map(&:reported_paths)
      end

      # A folder with one folder in it and nothing of its own reads as one, `fetch/api`:
      # the label to show, and the node whose contents to show under it.
      def collapsed
        label = name
        node = self
        while node.passes_through?
          node = node.children.values.first
          label = "#{label}/#{node.name}"
        end
        [label, node]
      end

      def passes_through?
        !reported? && failing_names.empty? && children.length == 1 && !children.values.first.children.empty?
      end

      def tally
        own = results.map { Tally.of(it) }.reduce(Tally.zero, :+)
        children.values.map(&:tally).reduce(own, :+)
      end

      def sorted_children = children.values.sort_by(&:name)

      # Every failing test name listed at this node and below.
      def listed_failures = failing_names.length + children.values.sum(&:listed_failures)
    end
  end
end
