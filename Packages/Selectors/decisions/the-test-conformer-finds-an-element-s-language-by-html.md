# The test conformer finds an element's language by HTML's rule, without the fallbacks

`DOMSelectorTree.language(of:)` takes the nearest `xml:lang` in the XML namespace, or `lang` in no namespace on an HTML or SVG element, and an empty value stops the walk as an unknown language; wpt's `lang-pseudo-class-empty-attribute.xhtml` needs both.
The pragma-set default language (`<meta http-equiv="content-language">`) and HTTP's `Content-Language` are not known to it: they are the document's, and Style's copy of the conformer should ask the document for them.
