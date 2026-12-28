# A sloppy function has an own caller that is null

%Function.prototype% gets the %ThrowTypeError% accessors (AddRestrictedFunctionProperties).
A sloppy ordinary function (a function declaration or expression, or one the Function constructor makes, that is neither strict, async, nor a generator) also gets an own `caller`: null, non-writable, non-enumerable, and non-configurable, as JavaScriptCore gives it.
That is the implementation extension ECMA-262 section 17.1 allows, and null never exposes a strict function; test262's tests of the extension (feature `caller`) read `f.caller` and expect no TypeError.
Rejected: only the restricted accessors, which made those tests fail on the inherited TypeError.
Rejected: tracking the real caller, which needs the call stack at every read for a non-standard extension.
The few tests that call or compare a real caller (`language/arguments-object/10.6-13-a-2.js` and `-a-3.js`, which accept only `undefined` in its place, and SpiderMonkey's in `staging/sm/regress`) are support decisions against it (`Tests/SupportDecisions/`); `undefined` would break the tests that expect null.
Rejected: an own `arguments` too, since nothing asks for it and each one costs every sloppy closure another property; reading `f.arguments` still throws through %Function.prototype%.
SpiderMonkey's tests in `staging/sm/extensions` that read `f.arguments` or a real `f.caller` are support decisions against it too.
