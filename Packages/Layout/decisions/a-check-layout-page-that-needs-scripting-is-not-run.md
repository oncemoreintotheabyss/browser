# A check-layout page that needs scripting is not run yet, not passed or failed

(issue 1008): no checks in the markup, a script file other than the harness's, or an inline script or event handler that uses any name beyond `checkLayout`, `window.onload`, and `document.fonts.ready.then`, read with JSLexer as a test-only dependency.
Strict on purpose: code after the last check (`negative-overflow.html` scrolls) also counts.
Rejected: running the checks anyway (11 pages passed with no checks or against a layout the script changes), and failing them (they would sit on the expected-failure list with nothing Layout can fix).
They run once scripting does (issue 1020).
