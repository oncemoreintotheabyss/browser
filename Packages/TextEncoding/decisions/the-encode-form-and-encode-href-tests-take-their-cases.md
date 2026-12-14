# The encode-form and encode-href tests take their cases from the subtests' names

Upstream builds each subtest from a code point and its own reference encoder's output (`eucjpEncoder` and the like), and writes both into the name ("U+AC00 가 %B0%A1").
WPTSubtests already runs the file to count it, so the names come with the count: the expectations are upstream's, computed by upstream's code, and nothing is transcribed.
The form or link is replaced by the "encode" hook, which both paths call; upstream compares the query percent-decoded, so comparing bytes is the same check.
Rejected: porting the reference encoders (a second copy of the algorithm under test) and building the expectations from the index files alone (the index tests here already do that, and it would not be upstream's oracle).
