# The builder's shadow of the tree is the stack of open elements and one parent pointer

Each entry holds the element's identifier, namespace, local name, token attributes, and the node it was last inserted into.
The parent is only read for elements on the stack (foster parenting asks for the table's parent, the adoption agency algorithm asks whether a node is in the tree), so it is only kept up to date there.
Rejected: a full shadow tree with child lists, which would be a second DOM.
