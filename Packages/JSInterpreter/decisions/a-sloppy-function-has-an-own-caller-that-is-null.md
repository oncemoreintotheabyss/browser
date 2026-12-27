# A sloppy function has an own caller that is null

%Function.prototype% gets the %ThrowTypeError% accessors (AddRestrictedFunctionProperties).
A sloppy ordinary function (a function declaration or expression, or one the Function constructor makes, that is neither strict, async, nor a generator) also gets an own `caller`: null, non-writable, non-enumerable, and non-configurable, as JavaScriptCore gives it.
That is the implementation extension ECMA-262 section 17.1 allows, and null never exposes a strict function; test262's tests of the extension (feature `caller`) read `f.caller` and expect no TypeError.
Rejected: only the restricted accessors, which made those tests fail on the inherited TypeError.
Rejected: tracking the real caller, which needs the call stack at every read and gives nothing test262's own tests check.
Only SpiderMonkey's tests in test262 staging (`staging/sm/regress`) read a real caller, so their runs are support decisions against it (`Tests/SupportDecisions/`).
Rejected: an own `arguments` too, since nothing asks for it and each one costs every sloppy closure another property; reading `f.arguments` still throws through %Function.prototype%.
