# document.all is an ordinary object

`HTMLAllCollection` is `[LegacyFalsy]`: in a browser, `document.all` is falsy, its `typeof` is "undefined", and it equals `undefined` and `null` loosely, so that old scripts that check `if (document.all)` take their non-IE path.
JavaScriptCore can make such an object only from inside the engine (its masquerades-as-undefined flag); its public C and Objective-C APIs offer no way to set it, so `document.all` here is a proxy over an ordinary object: truthy, with `typeof` "object".
Its legacy caller (`document.all(0)`) is left out too: an object that can be called has `typeof` "function", which would break more feature tests than a missing call does.
Making `document.all` undefined was rejected, since a page that reads `document.all.length` or names `HTMLAllCollection` then throws, as web-platform-tests' `xhr/responsexml-document-properties.htm` did.
Our own engine can implement `[LegacyFalsy]` properly when it replaces JavaScriptCore behind the same interface.
