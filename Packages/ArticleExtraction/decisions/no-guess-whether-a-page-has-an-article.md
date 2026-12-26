# No guess whether a page has an article

Mozilla's test pages also give `readerable`: a quick guess whether a page is worth looking at.
A browser needs one to offer its Reader mode on every page.

Ours looks for an article only when it is turned on, and then the answer is the article or nil, so there is no such guess to make.
The value is decided against, not "not yet", and `Tests/SupportDecisions/` says so for each page.
