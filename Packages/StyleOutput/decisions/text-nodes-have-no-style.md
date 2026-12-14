# Text nodes have no style

A text node holds text and nothing else; `style(of:)` answers its parent's style.
Rejected: storing a style on each text node (one more reference per text node that always equals the parent's inherited properties) and making the caller look up the parent (every caller would write the same two lines).
