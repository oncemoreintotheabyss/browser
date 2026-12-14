# Long ported fixtures were transcribed with throwaway scripts, which are not checked in

`gb18030-decoder.any.js`, `iso-2022-jp-decoder.any.js`, and `textdecoder-mistakes.any.js` are lists of dozens of vectors.
Their JSON fixtures were written by one-off Ruby scripts (the vectors copied into the script as data, or read from the upstream `decode(...)` lines) and the case counts checked against upstream by hand.
The fixture is the source of truth from then on; when upstream changes a test, edit the JSON.
Rejected: checking the scripts in (they parse JavaScript with regular expressions and would rot), and running them in the build (the suite is pinned, and a silent re-port could move expectations).
