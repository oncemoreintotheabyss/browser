# A text file is still refused

(exit 65), though DocumentLoader can load one as a `pre` document (`loadsTextDocuments`) and the Swift engine's tabs do (issue 1093).
The tool prints the tree an HTML parse builds; the `pre` document is the same few nodes for any text, which DocumentLoader's own tests cover, and refusing tells a caller who pointed it at a `.txt` file or a `text/plain` URL that it is not HTML.
Rejected: turning the flag on.
