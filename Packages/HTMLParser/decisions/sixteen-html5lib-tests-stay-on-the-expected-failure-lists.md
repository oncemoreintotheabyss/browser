# Sixteen html5lib tests stay on the expected-failure lists

All in `test3.test` (`<?a a`, `<?a a?`, and their siblings) look like upstream mistakes: the input is five characters long, the expected `eof-in-processing-instruction` is at column 4 where every other end-of-file error is one past the end, and the `?` variants do not have the `?` in their input.
Rejected: special-casing the column to match.
