# The "in body" start tags are looked up in three functions

One `switch` over every tag name is too long for the function length lint, so the tags are split by kind (document and blocks, formatting and embedded content, form controls and the rest) and each function's `default` hands on to the next.
Rejected: a dictionary from name to closure, which is harder to read against the specification and allocates.
