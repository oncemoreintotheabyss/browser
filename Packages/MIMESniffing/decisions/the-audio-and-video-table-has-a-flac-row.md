# The audio and video table has a FLAC row

(`fLaC`, `audio/flac`, after WAVE; issue 1141), which the standard lacks but web-platform-tests' `media-sniff.window.js` expects.
It is the row open pull request whatwg/mimesniff#219 adds, unchanged.
Rejected: waiting for the standard, which left FLAC served with a wrong type unplayable.
The pull request's other signatures (HLS, Matroska, AAC in ADTS, MPEG-TS, more MP4 brands) wait for it to merge: no test here expects them.
