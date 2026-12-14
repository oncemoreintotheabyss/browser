# Unknown names are invalid, with no case to hold them

Section 3.9 makes a selector with an unknown pseudo-class or pseudo-element invalid.
The one exception is appendix B: a pseudo-element starting with `-webkit-` that is not a function is valid and matches nothing, kept as `PseudoElement.unknownWebKit`.
