# `line-height: normal` is ascent plus descent plus line gap, unrounded

CSS asks only for a reasonable value based on the font.
`FontMetrics.normalLineHeight` adds the three numbers CoreText reports.
Not done: WebKit rounds each of the three to whole pixels, and adds 15% to the ascent of Times, Helvetica, and Courier to match what those fonts measured in classic Mac OS.
Layout will want both when it is compared with WebKit pixel for pixel; rounding is layout's call, and the 15% rule belongs here when that comparison starts.
