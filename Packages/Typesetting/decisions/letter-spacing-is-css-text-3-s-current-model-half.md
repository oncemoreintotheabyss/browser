# Letter spacing is CSS Text 3's current model: half on each side, none at line ends

`TextSpan.letterSpacing` and `wordSpacing` are per span, because they are inherited text properties and a span is a text node's text.
Letter spacing follows the current CSS Text 3 §7.2: half on each side of each typographic character unit, nothing at the start or end of a line, the average between units of two spacings, inserted after bidi reordering (`LetterSpacing`, applied by `LinePlacer` in visual order).
A unit is a shaped cluster or an atomic inline; adjacent atomic inlines are one unit; default-ignorable characters are none.
Rejected: the older model, which every browser shipped for years, of adding the whole spacing after every character including the last: the spec moved away from it, and web-platform-tests (`letter-spacing-trim-end-*`, `letter-spacing-trim-start-*`) test the new one.
The room between two units goes where the second unit is placed, after any inline box edge between them, so it is inside the box that the second unit is in.

Fitting counts letter spacing in text order (`AdvanceTable` charges each unit the gap to the unit before it and drops the first unit's), which equals the placed width except where bidi reordering puts units of different spacings side by side in another order.
Word spacing is added to each word separator's advance as soon as a run is shaped (`WordSpacing`), half on each side, so fitting and placing see the same widths.
Not done: suppressing letter spacing in cursive scripts (CSS Text 3 §7.2.1 asks for it; Arabic gets gaps between joined letters for now).
