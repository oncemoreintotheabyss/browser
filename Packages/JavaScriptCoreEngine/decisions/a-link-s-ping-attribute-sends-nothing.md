# A link's ping attribute sends nothing

Following an `a` or `area` element with a `ping` attribute navigates and sends no ping, by the owner's choice (#4125).
Hyperlink auditing exists for sites to track clicks, and the HTML Standard lets a user agent skip it: [step 2](https://html.spec.whatwg.org/multipage/links.html#hyperlink-auditing) is "Optionally, return".
Firefox ships with it off; Chrome and Safari send pings.
The attribute itself stays readable and settable by scripts.
`fetch/orb/tentative/ping.optional.html`, which waits for the pings, is listed in Fetch's support decisions.
Rejected: sending pings as Chrome and Safari do, and a setting that turns them on.
