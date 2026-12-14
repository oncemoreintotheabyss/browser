# "Reprocess the token" goes straight to the new insertion mode's rules

It does not go back through the tree construction dispatcher, so it cannot be diverted to the foreign content rules.
Every place the specification reprocesses, the current node is an HTML element or the token is the end of the file, so the dispatcher would pick the HTML rules anyway.
