# Paint containment is read in Paint, not turned into overflow by Style

`contain: paint` clips "as if overflow: visible was changed to overflow: clip at used value", so Paint reads `ComputedStyle.contain` where it reads `overflow` rather than Style rewriting the computed `overflow`, which would change what `getComputedStyle` reports.
On the root, whose `overflow` goes to the viewport and so is `visible` at used value, paint containment still clips to the root's padding box (section 3.5's used-value rule; WPT has no reftest of it).
Rejected: clipping nothing there, as the root's `overflow` does.
Limits: a ruby box is not told apart, since there is no ruby display type yet; and `overflow-clip-margin` is not in the computed style, so the clip is always the padding box.
