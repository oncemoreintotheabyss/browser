# An outside marker is placed after its list item is laid out

The box tree takes an outside `::marker` box out of the item's children (`Box.outsideMarkers`), so it makes no anonymous block and no line content, and is laid out as an inline-block: its width shrinks to fit, and its text (`white-space: pre` from the UA style sheet) keeps its trailing space.
Once the item is laid out, `OutsideMarker` finds the first line box in it, depth first through in-flow block fragments (floats and absolutely positioned boxes skipped, by node), and puts the marker's margin box against that line's start edge with its baseline on the line's.
The marker fragment is `kind: block`, not `atomicInline`, because it is not on a line, and it is the item's first child so it paints in tree order before the item's text.
Rejected: an `atomicInline` at the start of the first line with a negative offset (it would change the line's height and its `text-align`), and a child of the line's own block (the marker belongs to the item, and the line may be several blocks down).
CSS Lists 3 leaves the exact position to the browser; browsers put the marker's end against the line's start as here, so the space in `"• "` is the gap.
With no line box, the marker goes at the top of the content box.

The StyleOutput fixture `generated-content` gave its markers no style; Style's UA style sheet gives `::marker` `white-space: pre`, so the fixture now says so, and its fragment tree here and Paint's display list moved with the markers.
