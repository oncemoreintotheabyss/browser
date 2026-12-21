# The JSON benchmark is its own package, not a target in Infra

The benchmark times JSInterpreter's `JSON.parse` too, and JSInterpreter depends on Infra.
A benchmark target in Infra's own package that depends on JSInterpreter links Infra twice, once as the root package's target and once through JSInterpreter, and fails with duplicate symbols, as Infra's tests did with TextEncoding.
A separate package depends on Infra like any other, so it links once.
It also keeps Foundation and JavaScriptCore out of Infra's package, which imports nothing.

Timing is `ContinuousClock` with warm-up runs and a median, fastest, and slowest of repeated runs, written by hand: no third-party benchmark package, which would need an issue first, and the numbers are a report to read, not a check.
A regression threshold that fails a run is left for a later issue, once there are numbers to set it from.
