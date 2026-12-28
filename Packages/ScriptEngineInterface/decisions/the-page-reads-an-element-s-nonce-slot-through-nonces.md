# The page reads an element's nonce slot through nonces the engine gives the host

`CryptographicNonces` is a protocol the engine's bindings conform to, which they give the `DocumentHost` they reach the page through as its weak `cryptographicNonces`, as they give it `violationReporting`.
The engine keeps [[CryptographicNonce]], since its `nonce` IDL attribute and nonce hiding live there, and the page's Content Security Policy checks need the slot once hiding has emptied the attribute.
It answers nil for an element whose slot no change reached, and the page reads the attribute then, so that the engine reads no tree and the page may ask while the parser holds it.
Rejected: moving the slot into the DOM, because the DOM package has no notion of nonce hiding and every engine would have to keep it in step.
Rejected: having the engine leave the attribute alone and hide it only from scripts, because HTML empties the content attribute, which `getAttribute()` and serialization show.
It is weak because the bindings keep the host.
