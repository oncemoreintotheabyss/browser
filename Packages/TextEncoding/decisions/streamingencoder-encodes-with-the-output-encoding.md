# `StreamingEncoder` encodes with the output encoding

The standard asserts that nobody asks for the encoder of replacement or UTF-16; every caller first gets the output encoding, which is UTF-8 for those.
Doing that inside means a mistaken caller gets UTF-8 instead of a trap on web content.
