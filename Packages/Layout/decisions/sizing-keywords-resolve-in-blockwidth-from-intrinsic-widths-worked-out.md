# Sizing keywords resolve in `BlockWidth`, from intrinsic widths worked out once

`min-content`, `max-content`, and `fit-content` on `width`, `min-width`, and `max-width` (CSS Box Sizing 3, sections 3.1 and 5) go through `BlockWidth+SizingKeywords` wherever a width is resolved: blocks in normal flow (section 10.3.3's equation with the keyword's width, so `auto` margins center it), shrink-to-fit boxes, boxes beside floats, and absolutely positioned boxes.
They are content-box widths whatever `box-sizing` says.
`fit-content` is "min(max-content, max(min-content, stretch-fit))", the stretch-fit size being the containing block's width less margins (`auto` as 0), borders, and padding, or the space between the insets for an absolutely positioned box.
`stretch` is that stretch-fit size by itself, floored at 0; it needs no intrinsic widths, and contributes to them as `auto` does.
`BlockWidth(box:…)` works the box's intrinsic widths out once, and only when shrink-to-fit or a keyword needs them, since doing so lays out its text.
In intrinsic contributions a keyword counts as its own size under each constraint (`min-content` its min-content width for both, `max-content` its max-content width for both, `fit-content` like `auto`).
On the block axis those three behave as `auto`, which section 3.1 allows for a block container in horizontal writing.
`stretch` heights resolve in `BlockHeight` against `ContainingBlock`, whose `stretchHeight` stands in where percentages have no basis but a stretch does (a grid item's rows) or a different one (the insets of an absolutely positioned box).
A margin that would collapse with the containing block's own counts as 0 there (CSS Box Sizing 4, section 6.1), whether or not the containing block's height keeps the two apart, as the web-platform-tests check.
Rejected: resolving the keywords in Style (they need layout), and treating them as `auto` until flexbox needed them.
