# frozen_string_literal: true

module Conformance
  # Where a package's results in the report came from: the workflow run that
  # tested the package, and the commit it tested. Retested when the Conformance
  # workflow had to test the package itself instead of reusing CI's results.
  ResultSource = Data.define(:commit, :package, :retested, :run) do
    def to_data = { 'commit' => commit, 'package' => package, 'retested' => retested, 'run' => run }
  end
end
