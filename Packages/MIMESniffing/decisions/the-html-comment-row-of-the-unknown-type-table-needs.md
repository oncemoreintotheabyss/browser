# The HTML comment row of the unknown-type table needs no tag-terminating byte

`<!--` followed by any byte is HTML, as web-platform-tests' `html-comment.tentative.window.js` proposes and Chrome, Firefox, and Safari do.
Firefox changed to match the others for web compatibility; whatwg/mimesniff#205 asks the standard to follow.
`<!--` begins an HTML comment whatever comes after it.
Rejected: waiting for the standard, which leaves pages that start `<!--scaffold.-->` without a `Content-Type` shown as text.
