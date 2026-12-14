# A replaced box is a box with no children, sized before anything else

A replaced element (an image) is a `Box` with `replaced` set and no children, of kind `atomicInline` or `block`, so inline layout, floats, block flow, and Paint's ordering take it as they take an inline-block or a block, and `BlockLayout.layout` sends it to `layoutReplaced` before any block container work.
Its fragment is an ordinary `BoxFragment` with no children; Paint reads the image from `styledTree.replacedContent(of: node)` and draws it in the content box.
Rejected: a new `BoxFragmentKind` (`replaced`): every switch over the kinds in Paint and the engine would grow a case that does what `atomicInline` or `block` already does, and the styled tree already says which nodes are replaced.
Sizing is `ReplacedSize`, the arithmetic of sections 10.3.2, 10.6.2, and 10.4 alone, so it is tested without laying anything out.
Not-loaded images are 0 by 0 (see `ReplacedSize.Natural`), not CSS's 300 by 150, because that is what an `img` that is still loading looks like in browsers and pages would jump twice otherwise.
When a caller hands in margins already worked out (beside floats, absolutely positioned) they are kept, which places the box by its left edge: right for those beside floats, a known limit for absolutely positioned ones.
