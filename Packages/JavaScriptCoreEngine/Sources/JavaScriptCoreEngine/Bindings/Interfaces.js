// What every binding script uses to define interfaces, as Web IDL exposes them.
// https://webidl.spec.whatwg.org/#es-interfaces
(function (native, bindings) {
  "use strict";

  bindings.interfaces = {};

  // The WeakMap named `name` that every realm of the engine shares, through the agent object
  // the engine gives each realm's bindings. An interface that keeps its objects' state in it
  // lets an object made in one realm pass another realm's brand check, as Web IDL's checks
  // go by interface, not realm.
  // https://webidl.spec.whatwg.org/#implements
  bindings.sharedWeakMap = function (name) {
    const agent = bindings.agent ?? (bindings.agent = {});
    if (!Object.prototype.hasOwnProperty.call(agent, name)) agent[name] = new WeakMap();
    return agent[name];
  };

  // The Set named `name` that every realm of the engine shares. It lasts as long as the
  // engine, which outlives its pages, so it holds a page's objects only by WeakRef.
  bindings.sharedSet = function (name) {
    const agent = bindings.agent ?? (bindings.agent = {});
    if (!Object.prototype.hasOwnProperty.call(agent, name)) agent[name] = new Set();
    return agent[name];
  };

  // Reacts to a promise of ours with the `then` the realm began with, as a standard's "react"
  // does: a page may replace Promise.prototype.then, and would see each internal step. The
  // promise must be a real one, so a script that makes its own takes `Promise` when it loads,
  // as a page may replace that too.
  // https://webidl.spec.whatwg.org/#dfn-perform-steps-once-promise-is-settled
  const { apply } = Reflect;
  const { then } = Promise.prototype;
  bindings.react = (promise, fulfilled, rejected) => apply(then, promise, [fulfilled, rejected]);

  // Whether `object` is an ArrayBuffer of any realm: its byteLength getter accepts only
  // those. SharedArrayBuffers fail too.
  const arrayBufferByteLength =
    Object.getOwnPropertyDescriptor(ArrayBuffer.prototype, "byteLength").get;
  bindings.isArrayBuffer = function (object) {
    if (typeof object !== "object" || object === null) return false;
    try {
      Reflect.apply(arrayBufferByteLength, object, []);
      return true;
    } catch {
      return false;
    }
  };

  // Every realm's interface prototype objects, each with its interface's name.
  const interfacePrototypes = bindings.sharedWeakMap("interfacePrototypes");

  // Exposes an interface object on the global: writable, configurable, not enumerable. Its
  // members defined by then become enumerable.
  bindings.expose = function (name, constructor) {
    bindings.interfaces[name] = constructor;
    const { prototype } = constructor;
    if (prototype !== undefined && !interfacePrototypes.has(prototype)) interfacePrototypes.set(prototype, name);
    Object.defineProperty(globalThis, name, { value: constructor, writable: true, configurable: true });
    bindings.enumerateMembers(constructor);
  };

  // The name of the interface `object` is of, its most derived one, whichever realm made it,
  // or null for an ordinary object.
  bindings.interfaceName = function (object) {
    let prototype = Object.getPrototypeOf(object);
    while (prototype !== null) {
      const name = interfacePrototypes.get(prototype);
      if (name !== undefined) return name;
      prototype = Object.getPrototypeOf(prototype);
    }
    return null;
  };

  function enumerateOwn(object, skipped) {
    for (const name of Object.getOwnPropertyNames(object)) {
      if (skipped.includes(name)) continue;
      const descriptor = Object.getOwnPropertyDescriptor(object, name);
      if (descriptor.enumerable || !descriptor.configurable) continue;
      Object.defineProperty(object, name, { ...descriptor, enumerable: true });
    }
  }

  // Makes an interface's attributes and operations, regular and static, enumerable, as Web IDL
  // defines them; a class leaves its methods and accessors not enumerable. Symbol-keyed
  // members, such as @@iterator, stay as they are.
  // https://webidl.spec.whatwg.org/#es-attributes
  bindings.enumerateMembers = function (constructor) {
    enumerateOwn(constructor.prototype, ["constructor"]);
    enumerateOwn(constructor, ["length", "name", "prototype"]);
  };

  // The constructor of an interface that has none for scripts.
  bindings.illegalConstructor = function () {
    throw new TypeError("Illegal constructor");
  };

  // Gives an interface declared `iterable<K, V>` its entries(), keys(), values(), forEach(),
  // and @@iterator. `pairsOf(object)` returns the current [key, value] pairs, and throws for
  // an object that is not one of the interface's.
  // https://webidl.spec.whatwg.org/#es-iterable
  bindings.definePairIterable = function (constructor, name, pairsOf) {
    const iterators = new WeakMap();
    const iteratorPrototype = Object.create(
      Object.getPrototypeOf(Object.getPrototypeOf([][Symbol.iterator]())),
      {
        next: {
          value: function next() {
            const iteration = iterators.get(this);
            if (iteration === undefined) throw new TypeError("Illegal invocation");
            const current = pairsOf(iteration.target);
            if (iteration.index >= current.length) return { value: undefined, done: true };
            const [key, value] = current[iteration.index];
            iteration.index += 1;
            if (iteration.kind === "key") return { value: key, done: false };
            if (iteration.kind === "value") return { value, done: false };
            return { value: [key, value], done: false };
          },
          writable: true, enumerable: true, configurable: true,
        },
        [Symbol.toStringTag]: { value: `${name} Iterator`, configurable: true },
      });
    const makeIterator = (target, kind) => {
      pairsOf(target);
      const iterator = Object.create(iteratorPrototype);
      iterators.set(iterator, { target, kind, index: 0 });
      return iterator;
    };
    const methods = {
      entries() { return makeIterator(this, "key+value"); },
      keys() { return makeIterator(this, "key"); },
      values() { return makeIterator(this, "value"); },
      forEach(callback, thisArgument = undefined) {
        pairsOf(this);
        if (typeof callback !== "function") throw new TypeError("forEach needs a function");
        for (let index = 0; index < pairsOf(this).length; index++) {
          const [key, value] = pairsOf(this)[index];
          callback.call(thisArgument, value, key, this);
        }
      },
    };
    for (const method of ["entries", "keys", "values", "forEach"]) {
      Object.defineProperty(constructor.prototype, method, {
        value: methods[method], writable: true, enumerable: true, configurable: true,
      });
    }
    Object.defineProperty(constructor.prototype, Symbol.iterator, {
      value: methods.entries, writable: true, configurable: true,
    });
  };

  // A string converted as a USVString: lone surrogates become U+FFFD.
  // https://webidl.spec.whatwg.org/#es-USVString
  bindings.usvString = (value) => `${value}`.toWellFormed();

  // Copies a mixin's members onto an interface's prototype.
  // https://webidl.spec.whatwg.org/#idl-interface-mixins
  bindings.mixin = function (target, mixin) {
    for (const name of Reflect.ownKeys(mixin.prototype)) {
      if (name === "constructor") continue;
      Object.defineProperty(target.prototype, name,
        Object.getOwnPropertyDescriptor(mixin.prototype, name));
    }
  };

  // An attribute getter or setter function, named as Web IDL names them.
  function accessorNamed(name, accessor) {
    return Object.defineProperty(accessor, "name", { value: name, configurable: true });
  }

  // The setter of a [PutForwards=forwardName] attribute: gets the attribute as the object's
  // own property lookup finds it, so an overriding getter is honored, and sets forwardName on
  // what it returns through that object's own [[Set]], whose false is not an error. A setter
  // called with no argument sets undefined.
  // https://webidl.spec.whatwg.org/#PutForwards
  bindings.putForwards = function (name, forwardName) {
    return accessorNamed(`set ${name}`, {
      [name](value) {
        const target = this[name];
        if (typeof target !== "object" && typeof target !== "function" || target === null) {
          throw new TypeError(`${name} is not an object to forward to`);
        }
        Reflect.set(target, forwardName, value);
      },
    }[name]);
  };

  // The setter of a [Replaceable] attribute: a data property of the same name on the object
  // the setter is called on (the global, when none) takes the accessor's place, and a
  // TypeError when it cannot.
  // https://webidl.spec.whatwg.org/#Replaceable
  bindings.replaceableSetter = function (name) {
    return accessorNamed(`set ${name}`, {
      [name](value) {
        const target = this ?? globalThis;
        const descriptor = { value, writable: true, enumerable: true, configurable: true };
        if (!Reflect.defineProperty(target, name, descriptor)) {
          throw new TypeError(`${name} cannot be replaced`);
        }
      },
    }[name]);
  };

  // Defines a [Replaceable] readonly attribute `name` on the global, with `get` as its getter.
  bindings.defineReplaceable = function (name, get) {
    Object.defineProperty(globalThis, name, {
      get: accessorNamed(`get ${name}`, get),
      set: bindings.replaceableSetter(name),
      enumerable: true,
      configurable: true
    });
  };
})
