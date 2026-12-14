# `expires.html` and `domain.sub.html` are ported after all

(issue 1024), reversing the earlier choice to leave them out because they depend on the date and on the server's host names.
A fixed clock (`ManualClock`, 2023-11-14) stands in for "now", and wptserve's host names are written out.
The fixed clock also keeps `expires.html`'s 2027 date in the future, which the live suite will not.
The case arrays were evaluated once from the upstream files with a JavaScript engine to make the fixtures; nothing runs JavaScript at test time.
`multiple-samesite-attributes.https.html` is ported with the `Set-Cookie` values wptserve really sends, which have one `SameSite` each (a Python dict keeps one of two equal keys), not the two its script's docstring lists.
