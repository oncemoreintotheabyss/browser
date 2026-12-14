# `file:` URLs are potentially trustworthy, as Secure Contexts says user agents should treat them

`WebURL` gives them an opaque origin (the URL standard leaves it to the implementation), which would end the origin algorithm at its first step, so the URL check answers for `file:` itself.
