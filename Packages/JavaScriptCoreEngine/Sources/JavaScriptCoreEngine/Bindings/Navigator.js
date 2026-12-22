// Navigator and the window's navigator: NavigatorID's fixed members, onLine, and the Beacon
// standard's sendBeacon() when the page has fetch() and a URL parser. The members that need
// the user agent string or the user's languages are not here yet.
// https://html.spec.whatwg.org/multipage/system-state.html#the-navigator-object
// https://w3c.github.io/beacon/#sec-sendBeacon-method
(function (native, bindings) {
  "use strict";

  const making = Symbol("making a Navigator");
  const navigators = new WeakSet();

  function checked(object) {
    if (!navigators.has(object)) throw new TypeError("Illegal invocation");
  }

  class Navigator {
    constructor(token = undefined) {
      if (token !== making) bindings.illegalConstructor();
      navigators.add(this);
    }

    // NavigatorID's members that do not depend on the user agent string, as Safari answers
    // them in the standard's compatibility mode: "MacIntel" is the platform on a Mac, and on
    // an iPad asking for desktop sites.
    // https://html.spec.whatwg.org/multipage/system-state.html#navigatorid
    get appCodeName() { checked(this); return "Mozilla"; }

    get appName() { checked(this); return "Netscape"; }

    get platform() { checked(this); return "MacIntel"; }

    get product() { checked(this); return "Gecko"; }

    get productSub() { checked(this); return "20030107"; }

    get vendor() { checked(this); return "Apple Computer, Inc."; }

    get vendorSub() { checked(this); return ""; }

    // NavigatorOnLine: the page cannot tell, so it says what a connected browser does.
    get onLine() { checked(this); return true; }
  }
  Object.defineProperty(Navigator.prototype, Symbol.toStringTag, { value: "Navigator", configurable: true });

  if (bindings.fetch !== undefined && native.hasURLParsing()) {
    Object.defineProperty(Navigator.prototype, "sendBeacon", {
      value: function sendBeacon(url, data = null) {
        checked(this);
        if (arguments.length < 1) throw new TypeError("sendBeacon() needs a URL");
        const input = bindings.usvString(url);
        // BodyInit?: a stream cannot be extracted with the keepalive flag set.
        const body = data;
        if (body !== null && bindings.isReadableStream?.(body)) {
          throw new TypeError("sendBeacon() cannot send a stream: its request is keepalive");
        }
        const parsed = native.parseURL(input, native.documentBaseURL());
        if (parsed.length === 0) throw new TypeError(`"${input}" is not a valid URL`);
        const href = parsed[0];
        if (!href.startsWith("http:") && !href.startsWith("https:")) {
          throw new TypeError(`"${href}" is not an HTTP(S) URL`);
        }
        let mode = "no-cors";
        if (body !== null) {
          const { bytes, type } = bindings.extractBody(body);
          // The quota fetch() counts keepalive requests in flight against.
          if (!bindings.keepaliveRoomFor(bytes.length)) return false;
          if (type !== null && !native.isNoCORSSafelistedRequestHeader("Content-Type", type)) mode = "cors";
        }
        // Chromium does not queue a beacon its page would block as mixed content, and says so.
        if (native.blocksAsMixedContent(href)) return false;
        const init = { method: "POST", keepalive: true, credentials: "include", mode };
        if (body !== null) init.body = body;
        const request = new bindings.interfaces.Request(href, init);
        // The response's body is read to its end, as the network would, so that the beacon
        // stops counting against the quota.
        bindings.fetchAs(request, "beacon").then((response) => response.arrayBuffer()).catch(() => {});
        return true;
      },
      writable: true,
      enumerable: true,
      configurable: true
    });
  }

  bindings.expose("Navigator", Navigator);

  // [SameObject, Replaceable] readonly attribute Navigator navigator.
  const navigator = new Navigator(making);
  Object.defineProperty(globalThis, "navigator", {
    get() { return navigator; },
    set(value) {
      Object.defineProperty(globalThis, "navigator", { value, writable: true, enumerable: true, configurable: true });
    },
    enumerable: true,
    configurable: true
  });
})
