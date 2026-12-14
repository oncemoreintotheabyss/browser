# Encodings without a decoder yet decoded every byte to an error (no longer applies)

While the legacy decoders landed one family per PR, an encoding whose decoder was not written yet used `PendingDecoder`, which reported an error for each byte.
Rejected: trapping (a crash on web content), and a failable or throwing decoder constructor (an API that would have had to be removed again).
`PendingDecoder` was deleted with the Japanese decoders; every encoding now has its decoder.
