// WindowProxy: one object per iframe's browsing context that forwards to the global of its
// current window, so `contentWindow`, `window[0]`, a message's `source`, and the frame's own
// `window`, `self`, and `frames` stay the same object across its navigations. A top-level
// window has none: its global stands for itself. `globalThis` is always the global.
// A JavaScript Proxy cannot report a non-configurable property its target lacks, so the
// proxy reports one as configurable unless a script defined it through the proxy.
// https://html.spec.whatwg.org/multipage/nav-history-apis.html#the-windowproxy-exotic-object
(function (native, bindings) {
  "use strict";

  // Each proxy's record of the window it forwards to, shared by every realm.
  const records = bindings.sharedWeakMap("windowProxies");

  function handler(record) {
    return {
      get: (_, key) => Reflect.get(record.window, key),
      set: (_, key, value) => Reflect.set(record.window, key, value),
      has: (_, key) => Reflect.has(record.window, key),
      deleteProperty: (_, key) => Reflect.deleteProperty(record.window, key),
      ownKeys: () => Reflect.ownKeys(record.window),
      getPrototypeOf: () => Reflect.getPrototypeOf(record.window),
      setPrototypeOf: (_, prototype) => Reflect.setPrototypeOf(record.window, prototype),
      isExtensible: () => true,
      preventExtensions: () => false,
      getOwnPropertyDescriptor(target, key) {
        const descriptor = Reflect.getOwnPropertyDescriptor(record.window, key);
        if (descriptor !== undefined && !descriptor.configurable &&
          Reflect.getOwnPropertyDescriptor(target, key) === undefined) {
          descriptor.configurable = true;
        }
        return descriptor;
      },
      defineProperty(target, key, descriptor) {
        if (!Reflect.defineProperty(record.window, key, descriptor)) return false;
        if (descriptor.configurable === false) {
          Reflect.defineProperty(target, key, Reflect.getOwnPropertyDescriptor(record.window, key));
        }
        return true;
      },
    };
  }

  // A new proxy for an iframe's browsing context, which forwards to the window whose realm
  // is made with it as its `windowProxy`.
  bindings.makeWindowProxy = function () {
    const record = { window: undefined };
    const proxy = new Proxy({}, handler(record));
    records.set(proxy, record);
    return proxy;
  };

  // The global a proxy forwards to, or the value itself when it is not a proxy.
  bindings.windowOf = (value) => records.get(value)?.window ?? value;

  // Whether `value` is this realm's global or any window's proxy.
  bindings.isWindow = (value) => value === globalThis || records.has(value);

  // The object that stands for this realm's window: its proxy, made by the window holding
  // its iframe, or its global.
  if (bindings.windowProxy !== undefined) records.get(bindings.windowProxy).window = globalThis;
  bindings.window = bindings.windowProxy ?? globalThis;
})
