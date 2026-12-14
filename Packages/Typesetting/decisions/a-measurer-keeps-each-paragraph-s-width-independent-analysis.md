# A measurer keeps each paragraph's width-independent analysis

`ParagraphTypesetter` is split in two: `analysis(of:)` does what does not depend on the width (fonts, bidi levels, items, shaping each item whole, advances, inline boxes, breaking styles, break opportunities) into a plain-data `ParagraphAnalysis`, and `lines(of:availableWidth:)` fits and builds lines from it with a `ShapingSession` seeded with the items already shaped.
`TextMeasurer` keeps analyses in a `ParagraphAnalysisCache` keyed by the `Paragraph`, behind a `Mutex`, emptied at 4,096 paragraphs.
Measured with SwiftEngine's `ResizeBenchmark` (`long.html`, 137 KB, 661 paragraphs, 900 wide, release): line breaking went from 100 to 148 ms a layout to 37 ms at a new width with a warm measurer, layout from 158 ms to 91 ms, and a whole render (style, layout, paint) from 194 ms to 125 ms.
A fresh measurer gains too (layout 103 ms), because Layout measures a paragraph for its intrinsic widths and then for its lines.
The fake keeps no cache, so tests see every call do the whole work.
Rejected: caching whole `[TextLine]` results by width (a resize changes the width every time); a process-wide cache (a measurer's lifetime is the page's, which bounds what it keeps); holding the lock while analyzing (two threads asking for the same new paragraph may both make it, which is cheaper than serializing all shaping).
