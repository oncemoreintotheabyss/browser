# A request's `max-age=0` always validates

(but a fresh `immutable` response), though section 5.2.1.1 allows an age of 0: ages are whole seconds, so a response stored a moment ago has age 0, and Fetch's "no-cache" mode sends `max-age=0` to mean "validate whatever matches".
Rejected: Fetch validating every stored response in "no-cache" mode, which would also validate `immutable` ones on a reload.
