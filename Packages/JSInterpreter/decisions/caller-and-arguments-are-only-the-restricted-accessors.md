# `caller` and `arguments` are only the restricted accessors

%Function.prototype% gets the %ThrowTypeError% accessors (AddRestrictedFunctionProperties), and sloppy functions get no own `caller` or `arguments`, an implementation extension the specification allows but does not require. test262's tests of that extension (feature `caller`) fail; they used to pass only because `Function.prototype.caller` was missing.
