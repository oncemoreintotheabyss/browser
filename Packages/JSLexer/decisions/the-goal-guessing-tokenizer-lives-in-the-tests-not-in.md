# The goal-guessing tokenizer lives in the tests, not in the library

It is a heuristic and would be wrong as a public API; the parser is the real driver.
Rejected: shipping it as a convenience.
