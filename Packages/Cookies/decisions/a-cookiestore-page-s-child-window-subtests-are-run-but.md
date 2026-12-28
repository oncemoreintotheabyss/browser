# A cookiestore page's child-window subtests are run but not checked by name

(issue 3510).
`cookieStore_delete_domain.sub.https.html` and `cookieStore_set_domain_parsing.sub.https.html` import the subtests of a frame or popup with `fetch_tests_from_window`, and `WPTSubtests` counts only the page's own (#3752).
`WPTCookieStoreTests` checks the page's own subtests against the ratchet and leaves the names upstream's count lacks unchecked, only for a page that calls `fetch_tests_from_window`.
Rejected: porting the child pages as the `cookies` files are, since these pages run whole; and leaving the pages out until the count follows the child, which would leave their own subtests unrun.
Once #3752 lands, the child's subtests are counted and checked like any other.
