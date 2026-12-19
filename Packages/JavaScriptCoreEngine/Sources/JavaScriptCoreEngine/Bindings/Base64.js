// atob() and btoa(), over the page's forgiving-base64. A realm whose page has none has
// neither.
// https://html.spec.whatwg.org/multipage/webappapis.html#atob
(function (native, bindings) {
  "use strict";

  if (!native.hasBase64()) return;

  const define = (name, value) => {
    Object.defineProperty(globalThis, name, { value, writable: true, configurable: true, enumerable: true });
  };

  const invalidCharacter = (message) => bindings.makeDOMException("InvalidCharacterError", message);

  define("btoa", function btoa(data) {
    if (arguments.length < 1) throw new TypeError("btoa needs an argument");
    // https://webidl.spec.whatwg.org/#js-DOMString: a symbol throws a TypeError.
    const text = `${data}`;
    for (let index = 0; index < text.length; index++) {
      if (text.charCodeAt(index) > 0xFF) throw invalidCharacter("The string contains characters outside of Latin-1");
    }
    return native.forgivingBase64Encode(text);
  });

  define("atob", function atob(data) {
    if (arguments.length < 1) throw new TypeError("atob needs an argument");
    const decoded = native.forgivingBase64Decode(`${data}`);
    if (decoded === null) throw invalidCharacter("The string is not correctly encoded");
    return decoded;
  });
})
