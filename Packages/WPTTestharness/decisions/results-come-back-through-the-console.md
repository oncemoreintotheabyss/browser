# Results come back through the console

This package's `testharnessreport.js`, served in place of upstream's as a browser's runner serves its own, turns output off and writes the results as one marked line of JSON; the adapter reads it from the realm's console sink.
`ScriptEngineInterface` has no way to read a script's values back, by design, and needs none for this.
