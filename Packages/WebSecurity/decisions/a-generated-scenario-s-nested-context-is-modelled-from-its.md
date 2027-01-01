# A generated scenario's nested context is modelled from its source context list

(issue 1043).
The generated mixed-content and upgrade-insecure-requests files that run their subresource from a frame, a srcdoc or `data:` frame, or a worker are run as data, like the top-level ones: the scenario's `source_context_list` becomes the client (`SecurityFeaturesContext`), with HTML's policy container inheritance (`about:blank`, srcdoc, and `data:` keep their creator's CSP list), the ancestors' origins for Mixed Content 4.3, and Upgrade Insecure Requests 3.3's inheritance.
Rejected: waiting for a test server, frames, and workers in the engine (#1003), which would check the same calls into this package through a document layer that does not exist yet.
The document layer's own inheritance is still to be checked once it exists (#1043).
A `data:` worker has an opaque origin and no ancestors, and its mixed content follows its owner (#1595).
