// The realm's blob URL store, with URL.createObjectURL() and URL.revokeObjectURL(), and
// bindings.resolveBlobURL(), which gives the blob a parsed blob: URL names, as the URL parser
// would hand it on as the URL's blob URL entry: Request and XMLHttpRequest keep it, and the
// page's fetcher reads it. Defined only when URL and Blob are.
// https://w3c.github.io/FileAPI/#url-model
(function (native, bindings) {
  "use strict";

  const URL = bindings.interfaces.URL;
  if (URL === undefined || bindings.blobState === undefined) return;

  const store = new Map();

  // https://w3c.github.io/FileAPI/#unicodeBlobURL
  function randomUUID() {
    const hex = (count) => Array.from({ length: count }, () => Math.floor(Math.random() * 16).toString(16)).join("");
    const variant = (8 + Math.floor(Math.random() * 4)).toString(16);
    return `${hex(8)}-${hex(4)}-4${hex(3)}-${variant}${hex(3)}-${hex(12)}`;
  }

  const pageOrigin = () => native.parseURL(native.documentURL(), null)[1];

  // The URL serialized without its fragment, as the store keys it.
  const withoutFragment = (href) => {
    const hash = href.indexOf("#");
    return hash === -1 ? href : href.slice(0, hash);
  };

  // https://w3c.github.io/FileAPI/#dfn-createObjectURL
  function createObjectURL(obj) {
    if (arguments.length < 1) throw new TypeError("createObjectURL() needs an object");
    const blob = bindings.blobState(obj);
    if (blob === undefined) throw new TypeError("createObjectURL() needs a Blob");
    const url = `blob:${pageOrigin()}/${randomUUID()}`;
    store.set(url, blob);
    return url;
  }

  // https://w3c.github.io/FileAPI/#dfn-revokeObjectURL
  function revokeObjectURL(url) {
    if (arguments.length < 1) throw new TypeError("revokeObjectURL() needs a URL");
    const parsed = native.parseURL(bindings.usvString(url), null);
    if (parsed.length === 0 || parsed[1] !== pageOrigin()) return;
    // The URL whole: one with a fragment names no entry, though it resolves to one.
    store.delete(parsed[0]);
  }

  for (const method of [createObjectURL, revokeObjectURL]) {
    Object.defineProperty(URL, method.name, { value: method, writable: true, enumerable: true, configurable: true });
  }

  // The bytes and type of the blob a parsed URL names, or null.
  // https://w3c.github.io/FileAPI/#blob-url-resolve
  bindings.resolveBlobURL = (href) => {
    if (!href.startsWith("blob:")) return null;
    const blob = store.get(withoutFragment(href));
    return blob === undefined ? null : { bytes: blob.bytes, type: blob.type };
  };

  // The request fields that carry a blob URL entry to the page's fetcher: its type and its
  // bytes as a byte string.
  bindings.blobURLEntryFields = (entry) => [entry.type, bindings.toByteString(entry.bytes)];
})
