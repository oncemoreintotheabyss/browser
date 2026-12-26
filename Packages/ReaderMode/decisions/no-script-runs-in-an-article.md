# No script runs in an article

Decided by the owner (#3036): the document carries a Content Security Policy that loads only pictures, sound, and video, and runs nothing.
It stands before anything it governs.

The document is put together as a tree and then written out, so text from the page (title, author, site) is always escaped.
Rejected: putting the parts into a template as text, where one forgotten escape would let markup in.

Known limit: `*` in the policy stands for the network's schemes and the document's own, so the pictures of an article opened from a `file:` address may not load.
