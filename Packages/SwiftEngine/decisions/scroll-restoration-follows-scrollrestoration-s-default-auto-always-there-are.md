# Scroll restoration follows `scrollRestoration`'s default, `auto`, always (there are no scripts to set it to `manual`)

The position is saved when a navigation commits, not when it starts, so scrolling while a page loads counts.
Reload restores too, as browsers do.
Restoring wins over the fragment on traversal; a traversal to an entry whose position was never saved scrolls to its fragment.
