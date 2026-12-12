# frozen_string_literal: true

require_relative 'result_source'

module Conformance
  # Picks, from a package's conformance-<Package> artifacts as GitHub's API
  # lists them, the newest one whose results describe main: not expired, and
  # uploaded by a successful run, on main, of CI after a push or of the
  # Conformance workflow. Looks a run up, with the block, only when it needs to.
  class ArtifactChoice
    WORKFLOWS = %w[.github/workflows/ci.yml .github/workflows/conformance.yml].freeze

    def initialize(artifacts:, package:, &run)
      @artifacts = artifacts
      @package = package
      @run = run
    end

    def source
      candidates = @artifacts.reject { it.fetch('expired') }
                             .select { it.dig('workflow_run', 'head_branch') == 'main' }
                             .sort_by { it.fetch('created_at') }
                             .reverse
      run = candidates.lazy.map { @run.call(it.dig('workflow_run', 'id')) }.find { usable?(it) }
      return unless run

      ResultSource.new(commit: run.fetch('head_sha'), package: @package, retested: false, run: run.fetch('id'))
    end

    private

    def usable?(run)
      run.fetch('conclusion') == 'success' &&
        run.fetch('head_branch') == 'main' &&
        run.fetch('event') != 'pull_request' &&
        WORKFLOWS.include?(run.fetch('path'))
    end
  end
end
