# A parsed element's nonce is its content attribute until a change reaches it

HTML sets an element's [[CryptographicNonce]] slot in the `nonce` attribute's change steps, which run for the parser's attributes too.
The parser does not tell the bindings what it inserted, so `HTMLOrSVGElement.js` keeps a slot only for the elements whose `nonce` a script changed (the attribute through `setAttribute()`, `removeAttribute()`, or the namespaced and `Attr` forms, or the IDL attribute), and an element without one reads its content attribute.
The two agree until something empties the content attribute while keeping the slot, which only nonce hiding does, and hiding sets the slot from the content attribute first (`keepNonce`).
Rejected: walking the document for `nonce` attributes before each script in every document; only a document whose page gives a `ContentSecurityPolicyDelivery` is walked, for nonce hiding (see its decision).
Cloning copies slots only through `cloneNode()`; `importNode()` and a range's clones copy the content attribute, which is the slot's value unless a script set the IDL attribute.
