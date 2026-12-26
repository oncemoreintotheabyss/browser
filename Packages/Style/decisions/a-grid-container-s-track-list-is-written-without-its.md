# A grid container's track list is written without its used sizes

CSS Grid Layout 2, section 7.2.6, makes the resolved value of `grid-template-columns` and `grid-template-rows` on a grid container its used track sizes, with every track written out.
Style has no layout, so `getComputedStyle()` writes a grid container's list with its integer `repeat()`s written out and line names merged where they meet, but with its sizes as computed.
A list with `auto-fill` or `auto-fit` is written as computed, `repeat()` and all, since how many tracks it makes depends on the container's size.
Rejected: writing an automatic repetition out once, which matches the tests whose container fits one by chance and is wrong elsewhere.
Used sizes need a seam from Layout to the serializer, which is #3276.
