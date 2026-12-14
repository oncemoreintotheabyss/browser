# Layout measures through Typesetting, and tests with its fake

`StyledTextMeasurer` maps a `ComputedStyle` field for field onto a `FontRequest`, and asks Typesetting for a style's extents (`FontMetrics`) and a string's width (the one line of a one-span paragraph under `white-space: pre`).
When Typesetting resolves no font, the extents are an em box with Ahem's proportions, so lines keep a height.
Tests use Typesetting's `FixedWidthTextMeasurer`, whose numbers are Ahem's: ported wpt tests mostly use Ahem, so their geometry ports unchanged, and every expected file is exact arithmetic.
Rejected: a fake of Layout's own (it would differ from the one every other package tests with).
Until inline formatting contexts became paragraphs (the decision above), Layout also segmented text and broke lines itself, at spaces only and left to right.
