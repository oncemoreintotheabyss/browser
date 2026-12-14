# A text fragment says where its text came from and where its carets go

Selection names places in the DOM, and hit testing finds them from a point, so each `TextFragment` carries, for every UTF-16 offset into its `text` (end included), the offset into its text node's text (`sourceOffsets`) and the caret's distance from its left edge (`caretPositions`), and its `bidiLevel`.
White space processing keeps where each kept code unit came from (`SourcedText`): a space that stands for collapsed ones comes from the first, and the offset after it is the next kept character's, so a collapsed run of spaces is selected whole.
Caret positions come from the line's shaped runs (`CaretPositions`): a cluster is as wide as its glyphs' advances, and offsets inside a ligature share its width evenly; in right-to-left text they go down.
A tab's are its two edges; hanging spaces share their width evenly.
Rejected: shaping the fragment's text again in hit testing and in Paint (two more places that must shape exactly as Layout did, with fonts they would have to resolve again); one compressed map of the gaps instead of two arrays (smaller, but every reader would need the decoding, and a long page costs about 2 MB more as it is).
The JSON fixtures in `fragment-trees/` grew the three keys; `dump()` is unchanged, so no case moved.
