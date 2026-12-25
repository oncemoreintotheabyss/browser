# The tabs drawer scrolls as little as shows the whole selected tab

It does so whenever the selection changes, whoever changed it, when the drawer opens, and when the layout changes, so clicking a tab in view never moves the list.
The space above and below the tabs is the scroll view's content margins, not padding, because scrolling to a tab keeps it inside them, clear of the toggle that floats over the drawer's bottom corner.
After a layout change it scrolls in a task: done at once, it goes to where the tab was in the old layout.
Rejected: centering the selected tab, which would move the list on every switch.
