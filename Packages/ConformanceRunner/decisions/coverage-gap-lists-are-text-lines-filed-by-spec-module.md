# Coverage gap lists are text lines filed by spec module

A gap list entry is one line: the feature, a space, and an issue (`#3432`) or a support decision (`decisions/<file>.md`).
Each spec module has its own file, `Tests/CoverageGaps/<check>/<module>.txt`, so an issue for a module's long tail lists the same features its file does, and two pull requests on different modules never conflict.
The check fails on an entry in another module's file than upstream's, so the files stay filed as upstream files them.
JSON, as the errata and support-decision lists use, was rejected: an entry holds two short fields and no prose, and a line per entry makes each change one line of a diff.
One list per check was rejected: it would be hundreds of lines that every pull request touching a gap edits.
The reference is the line's last word, so a feature may hold spaces (an element and its attribute); a line whose last word is neither an issue nor a decision is all feature and fails as naming nothing.
Only an issue number or a file that exists in `decisions/` is accepted, not a URL, so a reference is checked offline.
