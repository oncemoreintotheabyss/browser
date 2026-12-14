# Pages are read with HTMLParser's tokenizer

It finds the scripts and the `<link rel=match>` of a page as a browser would, switching to script data, RAWTEXT, and RCDATA after the start tags that call for it.
Rejected: regular expressions over markup.
