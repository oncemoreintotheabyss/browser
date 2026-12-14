# The input is normalized into an array of Unicode scalars up front

Newline normalization, lookahead, reconsuming, and line and column numbers all become index arithmetic.
Rejected for now: tokenizing the string's UTF-8 in place, which uses a quarter of the memory for ASCII and is the likely next step for speed; correct comes first.
For reference, a release build tokenized 11.6 MB of ordinary markup in 0.37 s (about 30 MB/s) on an Apple Silicon Mac, measured once with a throwaway test.
