# frozen_string_literal: true

# The repo-level files (outside Packages/ and Apps/) that CI's package and app
# jobs actually read. A change to one of these can change any package's or
# app's build, so it tests everything. Any other repo-level file (Ruby tooling,
# specs, the Gemfile, lint configs for Ruby and Markdown, templates, docs) is
# checked by the repo lint job alone.
#
# When a package or app job starts reading another repo-level file, add it here.
module BuildInputs
  EVERY_BUILD = [
    '.github/workflows/ci.yml',     # the jobs themselves
    '.swiftlint.yml',               # every package's and app's script/lint
    'Brewfile',                     # installs SwiftLint for those jobs
    'script/affected-packages',     # decides what runs; a change to it is tested in full
    'script/cibuild',               # the package job's entry point
    'script/each-package',          # runs each package's own scripts
    'script/ensure-bootstrapped',   # every package's script/test brings its bootstrap up to date with it
    'script/fetch-suite',           # every package's script/bootstrap fetches suites with it
    'script/lib/package_graph.rb'   # script/affected-packages reads the dependencies with it
  ].freeze

  module_function

  def every_build?(path) = EVERY_BUILD.include?(path)
end
