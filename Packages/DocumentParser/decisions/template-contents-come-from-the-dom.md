# Template contents come from the DOM

The DOM gives every HTML `template` its contents when the element is created, owned by the document's inert template document as the standard says, and adopts and clones them.
The tree builder's `createTemplateContents` event now only names that fragment.
This replaced a side table here, whose contents were owned by the template's own document and which a `template` created through the DOM directly only got when a fragment was parsed into it.
The parser still creates elements in the document being parsed; inserting them into template contents adopts them into the inert document, which is the node document the standard's "create an element for the token" gives them.
