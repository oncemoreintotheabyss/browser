# There is no SharedArrayBuffer, even in a cross-origin isolated page

A realm has no `SharedArrayBuffer`, and a shared `WebAssembly.Memory` gives a plain `ArrayBuffer`, whatever headers the page came with (#3780).
This is the JavaScriptCore framework's default, and its public API has no switch for it, per context or per process.
The `jsc` shell has shared memory because it turns JavaScriptCore's `useSharedArrayBuffer` option on itself.
Rejected: setting that option from the app, by the `JSC_useSharedArrayBuffer` environment variable or by calling `JSC::Options::setOptions()` through `dlsym`.
Both are private: neither is API the App Store accepts, and either would give every realm in the process shared memory, not only a cross-origin isolated one.
Neither works anyway: on macOS 27.3 the option reads back false after either, and a new `JSContext` still has no `SharedArrayBuffer`.
So web-platform-tests that make a buffer with `/common/sab.js` fail their `SharedArrayBuffer` cases here, and a file that calls it at its top level fails as a whole; they stay expected failures.
The project's own engine behind `ScriptEngineInterface` lifts this.
