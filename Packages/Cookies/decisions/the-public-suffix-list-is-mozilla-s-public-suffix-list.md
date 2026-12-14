# The Public Suffix List is Mozilla's `public_suffix_list.dat`, committed unchanged in `Sources/Cookies/Resources/` and read once, lazily, through `Bundle.module` (`PublicSuffixList.bundled`)

`script/update-public-suffix-list` (Ruby) copies it from a pinned commit of [publicsuffix/list](https://github.com/publicsuffix/list), checking that its section markers are there; to update, change `COMMIT` in that script and the matching commit in `script/bootstrap`, run it, run `script/cibuild`, and commit both.
Rules in Unicode are converted to ASCII through `WebURL`'s host parser when the list is read, so they compare with hosts as URLs hold them; doing it at load (a few hundred rules) keeps the committed file byte-identical to upstream and needs no Punycode in Ruby.
The ICANN and private sections are both used, as browsers do for cookies.
The file is MPL 2.0 and keeps its license header; it is data read at run time, unmodified.
Rejected: generating Swift source from the list (16,000 lines, against the 400-line file limit, and a diff nobody can review), fetching the list at run time (a network dependency at launch and in tests), and Apple API (there is no public one).
