# Suites/wpt links only to the folders this package fetches

The web-platform-tests checkout is a cache every package fetches folders into, so a page that asks for a file outside this package's folders got it or not depending on what other packages had fetched (issue 3787).
`script/bootstrap` makes `Suites/wpt` a folder of links to the folders it fetches and nothing else, in place of `fetch-suite`'s link to the whole checkout.
Everything here reads the suite through `Suites/wpt`: `WPTTestharness`' pages, `WPTSubtests`' counts, the ported tests, and wptserve, whose document root is the folder above its `tools`.
A list of the folders in Swift, passed to each reader as `WPTSubtests`' `fetchedFolders` is, was rejected: wptserve reads files itself, so its answers, and what its Python handlers read, would still come from the whole checkout, and the list would repeat the bootstrap's.
A page that needs a file outside the folders fails until its folder is added to the bootstrap.
The folder is named after the commit because `ConformanceRunner` reads a suite's revision from the link's last component.
A package that uses this package's `WPTPageFetching` with its own `Suites/wpt` is not covered.
