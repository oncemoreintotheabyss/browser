# The port follows upstream's client and server line for line, including their quirks

a `[name, value]` entry in `expected_response_headers_missing` never fails (upstream looks the header up the wrong way), a 304 without `Server-Request-Count` counts as cached, and the server answers 999 when a request it expected to be conditional is not.
A test that the browser runner skips is not run.
