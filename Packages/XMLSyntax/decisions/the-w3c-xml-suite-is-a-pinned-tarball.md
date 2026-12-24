# The W3C XML suite is a pinned tarball

The W3C XML Conformance Test Suite is published only as a tarball (`https://www.w3.org/XML/Test/xmlts20130923.tar.gz`, revised 2013-09-23), not in a git repository, so `script/fetch-suite` cannot fetch it.
`script/bootstrap` downloads it, checks it against a pinned SHA-256, and unpacks it into the shared suite cache under the release's name, which links it at `Suites/xmlconf`, so the reported revision is `xmlts20130923`.
The row is `xmlconf` in the XML area, one result per catalog file the suite's `xmlconf.xml` includes, so the rows together cover the whole suite.
A `not-wf` test must be rejected and a `valid` one accepted; an `error` test may go either way.
`invalid` tests check validation, which XMLSyntax does not do, so they are reported as not supported rather than counted as passes for being well-formed.
Rejected: a fork in the project's organization, which would need a repository made from the tarball by hand and kept by nobody upstream.
