# Each package marks its tentative and proposal cases; the ratchet does not read paths

The ratchet could have marked every `wpt` row whose path is tentative by itself, but then the change that taught it would have changed the committed results of every package with such a row at once, in one pull request across many packages.
So a package opts in: it passes `CaseStanding(webPlatformTestPath:)` as a row's `standing`, or gives each case its own, and commits its moved results in its own pull request.
The ratchet stays blind to suite formats, as it is for everything else.
A case's standing is counted again under `standings` in the record, beside the row's counts rather than taken out of them, so a record without the field reads as it did and the report chooses what to leave out.
