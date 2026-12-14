# The tree follows ESTree's node types, not the specification's productions

ESTree is what every other JavaScript tool speaks, so trees can be cross-checked, and it is already the shape a compiler wants (one `binaryExpression`, not a chain of fifteen single-child productions).
The differences are listed under "The shape of the tree".
