# UTF-8 detection is on for local input only

(`file` URLs, and `isLocal` for standard input), and only when every byte decodes as UTF-8 and at least one is not ASCII.
The standard allows detection (step 8), discourages it for the network, and singles out UTF-8 detection over a whole local file as effective.
Rejected: always (web pages would sniff differently from other engines), and never (every local UTF-8 file without a `meta` would read as windows-1252).
