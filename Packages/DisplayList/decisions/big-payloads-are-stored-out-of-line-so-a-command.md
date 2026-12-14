# Big payloads are stored out of line, so a command is 72 bytes

`drawBorder`, `drawGlyphRun`, `fillRoundedRectangle`, and `pushRoundedClip` are `indirect` cases.
Without that, every command in the array would be as big as the biggest one (a border is about 280 bytes), and a page that is mostly rectangle fills and pops would pay for it on every append.
The cost is one allocation for each of the four bulky commands.
`DisplayListTests.commandsAreSmall` holds the line at 80 bytes.
Rejected: one struct per command behind a protocol (existentials, no synthesized `Codable`); a separate side table of payloads with indices in the commands (cheaper still, but no longer plain data a person can write by hand).
