# Creation methods accept any node as the document

Every creation method takes `in:`, the document the node is created for.
Passing a node that is not a document used to produce a node whose node document was not a document.
Now any node stands for its node document.
Rejected: trapping, and making `in:` a distinct `DocumentID` type, for the same reasons as "Kind-specific reads return nil for other kinds".
