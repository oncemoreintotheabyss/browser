# `:lang()` is matched here, by RFC 4647 extended filtering, from the language the tree reports

The host knows an element's content language; the filtering is the specification's and the same for every host.
Not done: canonicalizing tags and ranges and converting them to extlang form first (RFC 5646, section 4.5), which needs the language subtag registry.
A subtag that is not one to eight ASCII letters or digits makes a tag or range match nothing.
