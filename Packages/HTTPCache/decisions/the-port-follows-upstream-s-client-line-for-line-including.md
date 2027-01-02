# The port follows upstream's client line for line, including its quirks

A `[name, value]` entry in `expected_response_headers_missing` never fails (upstream looks the header up the wrong way), and a 304 without `Server-Request-Count` counts as cached.
A test that the browser runner skips is not run.
