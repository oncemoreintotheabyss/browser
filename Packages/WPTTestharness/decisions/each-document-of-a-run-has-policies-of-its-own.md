# Each document of a run has policies of its own

(#3904).
`DocumentPolicies` is one object per document, and the run asks it for the next document's: `delivered(by:)` a response's headers, or `inherited(from:in:)` the document a srcdoc, `blob:`, or `data:` one is made in.
It answers the run's own checks (scripts and requests) and sets the engine's services on the document's host, so a caller gives the run one value in place of one for each check.
Rejected: one set of checks for the run, each told which document asks; a `NodeID` names a different node in each frame's tree, so the checks could not tell the documents apart.
Rejected: keeping the separate `run` parameters beside it; a frame's document would then have needed a way to make each of them again.
An inherited list is cloned as the navigation starts, as the spec snapshots the policy container, so a `<meta>` the parent adds later does not change it.
It is cloned from the document the frame is in, not the one that navigates it: the two differ only when a hyperlink or a script in another document navigates the frame, and the run has no way from a request's client to that document's policies.
The frames stay counted and ordered for the whole run (`PageFrames`), through a `DocumentFrames` for each document.
