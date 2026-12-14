# `Accept-Language` is matched as a set of lowercased ranges with their qvalues, and a request whose only first choice is the stored `Content-Language`, exactly, is given that response

A range is not matched by prefix (`de` to `de-CH`, either way), and two first choices of equal quality do not count as preferring either, since the server may hold a variant for each.
Other `Vary`ing fields are still compared as they are.
