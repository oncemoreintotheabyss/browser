# Unsupported layout modes fall back to block flow

A flex, grid, or table container is a block container that starts a block formatting context; table parts are blocks; `inline-flex` and friends are inline-blocks.
A ruby container is a box of flow layout, its bases and annotations are inline boxes, and a run-in is an inline box (`Display.laidOut`), so ruby text follows its base on the line.
Rejected: dropping such boxes (content disappears) and trapping (a page with one flex container renders nothing).
Content in the wrong place is the most useful wrong answer for the milestones before those modes exist.
