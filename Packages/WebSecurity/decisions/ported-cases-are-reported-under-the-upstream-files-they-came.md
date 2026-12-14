# Ported cases are reported under the upstream files they came from

(issue 606), not as the fixture they live in: a case's file is its name up to the first colon and space, or the fixture group's `file`.
A file's upstream total is its counted subtests, or the cases run from it when more (a case run once per delivery).
A group that names a directory (`img-src/`, `worker-src/`) names each case after its file in it (issue 1042).
The ratchet lists stay per fixture.
Rejected: one result per fixture (the report could not tell which upstream files are covered).
