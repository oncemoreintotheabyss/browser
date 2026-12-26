// HTMLHyperlinkElementUtils, the URL members `a` and `area` share. The element's URL is its
// `href` parsed against its node document's base URL by the page's URL parser (`URLParsing`),
// read afresh each time rather than kept, since the standard sets it again whenever `href` or
// the base URL changes. A setter changes one part of the URL with the URL interface's setter,
// which the page's parser runs, and writes the URL back to `href`. Without the page's parser
// there is no URL.
// https://html.spec.whatwg.org/multipage/links.html#htmlhyperlinkelementutils
(function (native, bindings) {
  "use strict";

  const node = (object) => bindings.handle(object);

  // A URL's attributes by name, from the natives' flat list; null for an empty list, which is
  // a URL that did not parse.
  function record(flat) {
    if (flat.length === 0) return null;
    const found = {};
    for (let index = 0; index + 1 < flat.length; index += 2) found[flat[index]] = flat[index + 1];
    return found;
  }

  // The element's URL, or null when it has no `href` or the `href` does not parse.
  // https://html.spec.whatwg.org/multipage/links.html#reinitialise-url
  function url(element) {
    const href = native.getAttribute(node(element), "href");
    if (href === null) return null;
    return record(native.parseURLRecord(href, native.nodeBaseURL(node(element))));
  }

  // https://url.spec.whatwg.org/#cannot-have-a-username-password-port
  function cannotHaveUsernamePasswordPort(current) {
    return current.host === "" || current.protocol === "file:";
  }

  // A URL with an opaque path serializes its path right after the scheme, and that path never
  // starts with "/"; any other URL's serialization goes on with "//" or "/".
  // https://url.spec.whatwg.org/#url-opaque-path
  function hasOpaquePath(current) {
    return !current.href.slice(current.protocol.length).startsWith("/");
  }

  // Sets one attribute of the element's URL and writes the URL to `href`. Nothing happens
  // without a URL, or when `skip` says the URL is one the setter returns early for, which
  // leaves `href` as it was.
  // https://html.spec.whatwg.org/multipage/links.html#update-href
  function change(element, attribute, value, skip = () => false) {
    const input = bindings.usvString(value);
    const current = url(element);
    if (current === null || skip(current)) return;
    const changed = record(native.setURLAttribute(current.href, attribute, input));
    if (changed !== null) native.setAttribute(node(element), "href", changed.href);
  }

  // The URL serialized, the `href` attribute as it is when it does not parse, or the empty
  // string when there is none.
  // https://html.spec.whatwg.org/multipage/links.html#dom-hyperlink-href
  function href(element) {
    const attribute = native.getAttribute(node(element), "href");
    if (attribute === null) return "";
    return url(element)?.href ?? attribute;
  }

  class HTMLHyperlinkElementUtils {
    get href() { return href(this); }
    set href(value) { native.setAttribute(node(this), "href", bindings.usvString(value)); }

    // https://html.spec.whatwg.org/multipage/links.html#dom-hyperlink-origin
    get origin() { return url(this)?.origin ?? ""; }

    // https://html.spec.whatwg.org/multipage/links.html#dom-hyperlink-protocol
    get protocol() { return url(this)?.protocol ?? ":"; }
    set protocol(value) { change(this, "protocol", value); }

    // https://html.spec.whatwg.org/multipage/links.html#dom-hyperlink-username
    get username() { return url(this)?.username ?? ""; }
    set username(value) { change(this, "username", value, cannotHaveUsernamePasswordPort); }

    // https://html.spec.whatwg.org/multipage/links.html#dom-hyperlink-password
    get password() { return url(this)?.password ?? ""; }
    set password(value) { change(this, "password", value, cannotHaveUsernamePasswordPort); }

    // https://html.spec.whatwg.org/multipage/links.html#dom-hyperlink-host
    get host() { return url(this)?.host ?? ""; }
    set host(value) { change(this, "host", value, hasOpaquePath); }

    // https://html.spec.whatwg.org/multipage/links.html#dom-hyperlink-hostname
    get hostname() { return url(this)?.hostname ?? ""; }
    set hostname(value) { change(this, "hostname", value, hasOpaquePath); }

    // https://html.spec.whatwg.org/multipage/links.html#dom-hyperlink-port
    get port() { return url(this)?.port ?? ""; }
    set port(value) { change(this, "port", value, cannotHaveUsernamePasswordPort); }

    // https://html.spec.whatwg.org/multipage/links.html#dom-hyperlink-pathname
    get pathname() { return url(this)?.pathname ?? ""; }
    set pathname(value) { change(this, "pathname", value, hasOpaquePath); }

    // https://html.spec.whatwg.org/multipage/links.html#dom-hyperlink-search
    get search() { return url(this)?.search ?? ""; }
    set search(value) { change(this, "search", value); }

    // https://html.spec.whatwg.org/multipage/links.html#dom-hyperlink-hash
    get hash() { return url(this)?.hash ?? ""; }
    set hash(value) { change(this, "hash", value); }

    // The stringifier runs `href`'s getter steps.
    // https://webidl.spec.whatwg.org/#es-stringifier
    toString() { return href(this); }
  }

  bindings.HTMLHyperlinkElementUtils = HTMLHyperlinkElementUtils;
})
