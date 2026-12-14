# A stored response is found by the URL without its fragment; a request is matched with `Vary` by each named field's values, split at commas, trimmed, and joined

Several entries may share a URL, one per `Vary` selection; a new response replaces the ones its request would have selected.
`Vary: *` is never stored, since it never matches.
