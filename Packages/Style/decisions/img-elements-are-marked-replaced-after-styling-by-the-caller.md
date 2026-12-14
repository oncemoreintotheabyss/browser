# `img` elements are marked replaced after styling, by the caller's images

Which elements are replaced is HTML's rendering section, so it is here; whether an image has loaded and how big it is is the caller's, who fetches and decodes.
So styling stays as it was, and `StyledDocument.markImages(in:content:)` afterwards sets `StyleOutput.ReplacedContent` on every HTML `img`, with what the caller hands back for each element (`imageElements(in:)` lists them, so it can load them first).
A new image arriving means marking again on a fresh copy of the styled document, not styling again.
Rejected: a loader protocol passed into `styleDocument` (as stylesheets are), which would make styling wait for images or make the tree depend on timing.
The `width` and `height` attributes are presentational hints like `li value` (`ImageDimensions`), parsed by HTML's rules for dimension values; the `aspect-ratio` hint waits for `aspect-ratio` in the computed style.
Not yet: `alt` text in place of a broken image, `<input type=image>`, and `<video>`.
An `object` is marked by its own call, `markObjects`, whose closure answers nil for "not an image": only the caller knows the fetched type, and an `object` that is not showing an image must keep its fallback children, where an `img` is replaced even while loading.
Rejected: listing `object` in `imageElements`, which would have every caller that reads `src` mark objects replaced with nothing.
A `canvas` needs nothing from the caller, so styling marks it (`markCanvases`) as embedded content when the environment's `scripting` is `enabled` or `initialOnly` (scripts ran), and leaves it showing its fallback content when it is `none` (issue 1354): HTML ties both `canvas` and `noscript` to whether scripting is enabled, and the user-agent stylesheet already hides `noscript` under `@media (scripting)`, so one flag decides both.
A caller that styles scripted pages (SwiftEngine, RenderPage, Layout's check-layout harness) passes `enabled`.
Its `width` and `height` attributes are not dimension hints; the `aspect-ratio` hint they also map to waits as `img`'s does.
Text-entry `input`s and `textarea`s are marked the same way (`markFormControls`), so Layout sizes them as atomic boxes with no flow inside; HTML calls them widgets and sets `width` from `size`, but a natural size gives the same boxes and needs nothing from Layout.
A character is `1ch` (HTML's "average character width" has no CSS metric) and a line the used line height.
Known limits: they draw nothing (no border, no value, a `textarea`'s text hidden), and both natural dimensions make Layout keep their ratio, which browsers' controls do not have (issue 1223).
The other `input` types, `select`, and `button` are not replaced.
