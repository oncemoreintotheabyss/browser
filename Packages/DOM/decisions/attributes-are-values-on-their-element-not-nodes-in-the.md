# Attributes are values on their element, not nodes in the tree

Chosen: an element's attributes are a list of plain values (namespace, prefix, local name, value) stored with the element (since moved into one array for the whole tree; see "Attributes in one array for the whole tree").

Rejected: an `Attr` node per attribute, as the standard's IDL has it.
Attributes never participate in the tree (no parent, no children, no siblings), so making each one a row would spend 28 bytes of links on nothing, and the parser, selector matching, and style only ever want name and value.
The Bindings package can give scripts `Attr` objects whose identity is (element, namespace, local name); detached `Attr` nodes (`createAttribute`, `setAttributeNode`) can be added then as a side table without changing how elements store attributes.
