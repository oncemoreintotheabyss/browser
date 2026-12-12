# frozen_string_literal: true

require 'open3'
require_relative '../build_inputs'

module Conformance
  # Whether a package's results from an earlier commit are out of date at
  # HEAD: by script/affected-packages' rules, the package, a package it
  # depends on, or a file every build reads changed since. A commit HEAD does
  # not descend from, or that the clone lacks, counts as changed.
  class ChangedSince
    def initialize(graph:, root:)
      @graph = graph
      @root = root
      @affected = {}
    end

    def changed?(package, commit:)
      affected = @affected[commit] ||= affected_since(commit)
      affected == :everything || affected.include?(package)
    end

    private

    def affected_since(commit)
      return :everything unless ancestor?(commit)

      changed = git('diff', '--name-only', commit, 'HEAD').lines(chomp: true)
      return :everything if changed.any? { BuildInputs.every_build?(it) }

      changed_packages = changed.filter_map { it.split('/')[1] if it.start_with?('Packages/') }.uniq
      @graph.with_dependents(changed_packages & @graph.packages)
    end

    def ancestor?(commit)
      _, status = Open3.capture2e('git', 'merge-base', '--is-ancestor', commit, 'HEAD', chdir: @root)
      status.success?
    end

    def git(*arguments)
      output, status = Open3.capture2('git', *arguments, chdir: @root)
      abort "failed: git #{arguments.join(' ')}" unless status.success?

      output
    end
  end
end
