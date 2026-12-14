# A decoder that finishes before its input ends stays finished until the stream is flushed

The replacement decoder returns finished on its second byte.
`StreamingDecoder` then ignores the rest of that chunk and every later chunk, so a whole stream yields one U+FFFD, as "process a queue" does for the whole input.
Rejected: starting a new decoder instance on the next chunk, which would emit one U+FFFD per chunk.
