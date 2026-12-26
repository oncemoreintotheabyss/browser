# How an article looks

Decided by the owner (#3036): 20px text with a line height of 1.6, in a column at most 34em wide, about 75 characters; the system's own background, text, and link colors; the title, then the author, site, and date in small gray text.
`serif` is `ui-serif, Georgia, serif`, and `sansSerif` is `system-ui, sans-serif`.

The gray is `#6e6e73`, and `#98989d` on a dark background, not the system's `GrayText`: that is for controls that are switched off, and too faint to read.
It is written twice, first without `light-dark()`, for an engine that does not know it.

A table goes in a box of its own that scrolls sideways.
Rejected: `display: block` on the table, which needs no box, but VoiceOver may then not read it as a table.

A date is written for the reader's locale.
A moment is on the day it was in the reader's time zone; a bare day stays that day.
One in a form not known here is shown as the page has it.
