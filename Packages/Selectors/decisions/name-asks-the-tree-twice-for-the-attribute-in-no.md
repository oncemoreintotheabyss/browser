# `[*|name]` asks the tree twice: for the attribute in no namespace, and for the ones in a namespace

HTML's rules (lowercase names, case-insensitive values of some attributes) are about attributes in no namespace only, so the matcher has to know which kind a value came from: `[*|lang='a']` must not match `xml:lang="A"` on an HTML element, though `[lang='a']` matches `lang="A"`. wpt's `attribute-case/semantics.html` found this.
Rejected: one protocol method returning every value with that local name, which loses the distinction.
