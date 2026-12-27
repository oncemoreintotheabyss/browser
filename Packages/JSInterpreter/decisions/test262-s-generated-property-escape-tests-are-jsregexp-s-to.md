# test262's generated property escape tests are JSRegExp's to report

`built-ins/RegExp/property-escapes/generated` and its `strings` folder are left out of a full run's results: no record, not even skips.
JSRegExp's `test262 generated RegExp` row runs and reports the same files in release mode, and the conformance site adds both rows into the JavaScript area, so reporting them here as skipped counted them twice.
Rejected: running them here in a release build, which would count their passes twice as well, and running them in debug, about an hour of CPU at today's speed.
Naming them to `script/test` still runs them here, unreported.
A directory JSInterpreter runs in full, such as `unicodeSets/generated`, is JSInterpreter's to report instead (issue 3618).
