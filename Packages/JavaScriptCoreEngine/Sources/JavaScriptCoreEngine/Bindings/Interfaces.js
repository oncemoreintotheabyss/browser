// What every binding script uses to define interfaces, as Web IDL exposes them.
// https://webidl.spec.whatwg.org/#es-interfaces
(function (native, bindings) {
  "use strict";

  bindings.interfaces = {};

  // Exposes an interface object on the global: writable, configurable, not enumerable.
  bindings.expose = function (name, constructor) {
    bindings.interfaces[name] = constructor;
    Object.defineProperty(globalThis, name, { value: constructor, writable: true, configurable: true });
  };

  // The constructor of an interface that has none for scripts.
  bindings.illegalConstructor = function () {
    throw new TypeError("Illegal constructor");
  };

  // Copies a mixin's members onto an interface's prototype.
  // https://webidl.spec.whatwg.org/#idl-interface-mixins
  bindings.mixin = function (target, mixin) {
    for (const name of Reflect.ownKeys(mixin.prototype)) {
      if (name === "constructor") continue;
      Object.defineProperty(target.prototype, name,
        Object.getOwnPropertyDescriptor(mixin.prototype, name));
    }
  };
})
