// The value sanitization algorithm of an input element's type, for the types whose rule
// needs no other attribute and no date or time parsing: the other types (`range`, whose
// default depends on `min` and `max`, and the date and time types) keep their value as it is.
// https://html.spec.whatwg.org/multipage/input.html#value-sanitization-algorithm
(function (native, bindings) {
  "use strict";

  const stripNewlines = (value) => value.replace(/[\r\n]/g, "");
  const trimWhitespace = (value) => value.replace(/^[\t\n\f\r ]+|[\t\n\f\r ]+$/g, "");

  // https://html.spec.whatwg.org/multipage/common-microsyntaxes.html#valid-floating-point-number
  const isValidFloatingPointNumber = (value) => /^-?(?:[0-9]+(?:\.[0-9]+)?|\.[0-9]+)(?:[eE][-+]?[0-9]+)?$/.test(value)
    && Number.isFinite(Number(value));

  const sanitizers = {
    color: (value) => (/^#[0-9a-fA-F]{6}$/.test(value) ? value.toLowerCase() : "#000000"),
    email: (value) => trimWhitespace(stripNewlines(value)),
    number: (value) => (isValidFloatingPointNumber(value) ? value : ""),
    password: stripNewlines,
    search: stripNewlines,
    tel: stripNewlines,
    text: stripNewlines,
    url: (value) => trimWhitespace(stripNewlines(value)),
  };

  bindings.sanitizedInputValue = (type, value) => (sanitizers[type] ?? ((given) => given))(value);
})
