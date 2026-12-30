# How the page keeps the reader's place

A page is laid out again when more of it arrives, and when its view is resized or zoomed.
`showKeepingTheReadersPlace` then tries, in order: where the document starts, if the reader has not scrolled; the element the page was snapped to; and CSS Scroll Anchoring's anchor.
Starting and snapping come first because each names an element to be aligned, and an anchor only keeps an offset.

`ScrollAnchors` lists the boxes that may be anchors when the page is made, off the main actor, so choosing one on the main actor only follows a path down the list.
Its order is the fragment tree's, where an absolutely positioned box is in its containing block, which is how the specification reaches those too.

The anchor is measured by its element, not by a pseudo-element's own box, since only elements are known from one rendering to the next.

None of the specification's suppression triggers are looked for.
They guard against scripts that move content while the page scrolls, and scripts cannot yet change a shown page (#3869).
A late stylesheet changes the same properties, but there keeping the reader's place is what is wanted.

After a zoom the view is always told where it is, even at the same place on the page: it scrolls in its own units, which the zoom changes.

Rejected: the element under the middle of the view's top edge, which was used before.
It ignored `overflow-anchor` and `scroll-padding`, and picked fixed boxes, which never move.
