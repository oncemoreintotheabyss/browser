# Inline-blocks shrink to fit with simplified intrinsic widths

Width `auto` on an inline-block is shrink-to-fit (CSS 2, section 10.3.9), from min-content and max-content widths computed by `IntrinsicWidths`: for inline content, the widest line when broken at every opportunity and at none, through the same breaker; for block content, the largest child contribution.
Percentages of the containing block resolve against 0, and a percentage `width`, `min-width`, or `max-width` counts as `auto` and none while computing them.
Rejected for now: CSS Box Sizing 3's full contribution rules (cyclic percentage handling, `min-content` keywords), which nothing needs yet.
