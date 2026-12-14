# Failures: `http` and `https` are fetched through the transport directly so a `URLError`'s code can be sorted into the contract's reasons (host not found, cannot connect, no network, timed out, TLS, cancelled); the loader's own errors (unreadable file, not HTML, unsupported scheme) are `other` with the loader's message

`DocumentLoader.load` would have reduced the transport's error to a string.
DocumentLoader's `transportFailed` should carry the error's kind (#223).
