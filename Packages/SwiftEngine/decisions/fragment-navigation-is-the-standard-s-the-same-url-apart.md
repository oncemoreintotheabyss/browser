# Fragment navigation is the standard's: the same URL apart from the fragment, and a fragment present (so `page.html` from `page.html#x` fetches, and `page.html#` scrolls to the top without fetching), whether typed or clicked

It pushes an entry for the same document and does not cancel a navigation under way, as in the standard.
A traversal to an entry of the same document cancels one, as other traversals do.
No `hashchange` event (no scripts) and no `:target` (Style has no hook for it).
