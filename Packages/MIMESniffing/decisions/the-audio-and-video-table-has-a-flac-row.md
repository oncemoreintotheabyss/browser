# The audio and video table has a FLAC row

(`fLaC`, `audio/flac`, after WAVE; issue 1141), which the standard lacks but web-platform-tests' `media-sniff.window.js` expects.
It is the row open pull request whatwg/mimesniff#219 adds, unchanged.
Rejected: waiting for the standard, which left FLAC served with a wrong type unplayable.
`media-sniff.window.js`'s six FLAC cases are listed as supported ahead of the standard in `Tests/SupportDecisions/`, so the report shows them as a decision rather than unexplained passes.
The pull request's other signatures (HLS, Matroska, AAC in ADTS, MPEG-TS, more MP4 brands) wait for it to merge: no test here expects them.
