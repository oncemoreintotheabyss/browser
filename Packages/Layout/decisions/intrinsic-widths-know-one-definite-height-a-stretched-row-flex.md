# Intrinsic widths know one definite height: a stretched row flex item's

(issue 1124), carried as `IntrinsicWidths.definiteHeight` to the replaced boxes directly inside it, whose percentage heights (and so, through their ratios, widths) resolve against it.
Known limit: boxes further down, and boxes whose own `height` is definite, are still measured with percentage heights as `auto` (issue 1168).
Rejected: threading a full containing block through every intrinsic width, a larger change than the pages need yet.
