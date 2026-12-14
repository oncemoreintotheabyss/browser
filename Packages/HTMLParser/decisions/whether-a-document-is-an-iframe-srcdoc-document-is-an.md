# Whether a document is an iframe srcdoc document is an initializer argument

It is a fact about the consumer's document (its URL is `about:srcdoc`), and the "initial" insertion mode reads it to skip the quirks decision.
The DOCTYPE's own parse error is still reported, as the specification says.
The "parser cannot change the mode" flag is left out: nothing in the HTML standard sets it.
Rejected: an options struct for one boolean, and taking the document URL (URL matching is not this package's job).
