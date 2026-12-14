# test262 is used as two ratchets, Tokenize and Reject

, described under Conformance.
Rejected: hand-picking "purely lexical" negative tests one by one (a list to maintain by judgment); instead whole lexical directories are run and the tests that need a parser are the expected failures.
Rejected: retrying a failed `/` under the other goal in the test driver (it would hide lexer bugs).
