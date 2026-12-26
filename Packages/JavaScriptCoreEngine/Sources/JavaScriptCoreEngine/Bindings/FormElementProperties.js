// A form element's wrapper as a legacy platform object: a proxy gives it the indexed
// properties of its `elements` and the named properties of its controls and images, with the
// past names map, as HTMLFormElement's indexed and named getters, [LegacyOverrideBuiltIns],
// and [LegacyUnenumerableNamedProperties] have it. Neither getter has a setter.
// https://html.spec.whatwg.org/multipage/forms.html#the-form-element
// https://webidl.spec.whatwg.org/#es-legacy-platform-objects
(function (native, bindings) {
  "use strict";

  // A property name that is an array index, as a number; undefined for any other name.
  // https://webidl.spec.whatwg.org/#dfn-array-index-property-name
  function index(name) {
    if (typeof name !== "string" || !/^(0|[1-9][0-9]*)$/.test(name)) return undefined;
    const number = Number(name);
    return number < 4294967295 ? number : undefined;
  }

  const isImage = (handle) =>
    native.localName(handle) === "img" && native.namespaceURI(handle) === "http://www.w3.org/1999/xhtml";

  function rootOf(handle) {
    let root = handle;
    for (let parent = native.parent(root); parent !== null; parent = native.parent(root)) root = parent;
    return root;
  }

  // The named properties of the form with this handle.
  function namedProperties(form) {
    // The past names map: the element each name last gave alone. An element that has left
    // the form has no past names in it.
    const pastNames = new Map();
    const ownerOf = (handle) => isImage(handle) ? bindings.formImages(form).includes(handle) : bindings.formOwner(handle) === form;
    const pastName = (name) => {
      const element = pastNames.get(name);
      if (element === undefined) return null;
      if (ownerOf(element)) return element;
      pastNames.delete(name);
      return null;
    };

    // The controls `name` names, or else the images it names.
    const candidates = (name) => {
      const controls = bindings.handlesNamed(bindings.formControls(form), name);
      return controls.length > 0 ? controls : bindings.handlesNamed(bindings.formImages(form), name);
    };

    // https://html.spec.whatwg.org/multipage/forms.html#dom-form-nameditem
    const valueOf = (name) => {
      if (name === "") return null;
      const named = candidates(name);
      if (named.length === 0) {
        const past = pastName(name);
        return past === null ? null : bindings.wrap(past);
      }
      if (named.length > 1) return bindings.radioNodeList(() => candidates(name));
      pastNames.set(name, named[0]);
      return bindings.wrap(named[0]);
    };

    // The supported property names: each control's and image's ID and `name`, then its past
    // names, in tree order, without repeats.
    // https://html.spec.whatwg.org/multipage/forms.html#the-form-element:supported-property-names
    const supportedNames = () => {
      const named = new Set([...bindings.formControls(form), ...bindings.formImages(form)]);
      const names = [];
      for (const handle of native.getElementsByTagName(rootOf(form), "*")) {
        if (named.has(handle)) names.push(native.getAttribute(handle, "id"), native.getAttribute(handle, "name"));
        for (const [name, element] of pastNames) {
          if (element === handle && pastName(name) !== null) names.push(name);
        }
      }
      return [...new Set(names.filter((name) => name !== null && name !== ""))];
    };
    return { valueOf, supportedNames };
  }

  function formWrapper(target, form) {
    const controls = () => bindings.formControls(form).map(bindings.wrap);
    const named = namedProperties(form);
    // The named property visibility algorithm: with [LegacyOverrideBuiltIns], a supported name
    // the object does not have as its own property, whatever its prototype chain has.
    // https://webidl.spec.whatwg.org/#legacy-platform-object-property-visibility
    const namedProperty = (name) => {
      if (typeof name !== "string" || index(name) !== undefined) return null;
      if (Object.prototype.hasOwnProperty.call(target, name)) return null;
      return named.valueOf(name);
    };
    return new Proxy(target, {
      get(target, name, receiver) {
        const position = index(name);
        if (position !== undefined) return controls()[position];
        return namedProperty(name) ?? Reflect.get(target, name, receiver);
      },
      has(target, name) {
        const position = index(name);
        if (position !== undefined) return position < controls().length;
        return namedProperty(name) !== null || Reflect.has(target, name);
      },
      // https://webidl.spec.whatwg.org/#legacy-platform-object-ownpropertykeys
      ownKeys(target) {
        const indices = [...controls().keys()].map(String);
        const names = named.supportedNames().filter((name) => namedProperty(name) !== null);
        return indices.concat(names, Reflect.ownKeys(target));
      },
      // https://webidl.spec.whatwg.org/#LegacyPlatformObjectGetOwnProperty
      getOwnPropertyDescriptor(target, name) {
        const position = index(name);
        if (position !== undefined) {
          const element = controls()[position];
          if (element === undefined) return undefined;
          return { value: element, writable: false, enumerable: true, configurable: true };
        }
        const value = namedProperty(name);
        if (value !== null) return { value, writable: false, enumerable: false, configurable: true };
        return Reflect.getOwnPropertyDescriptor(target, name);
      },
      // [[Set]] ignores named properties, so a setter on the prototype runs even when a named
      // property shadows it; with no indexed setter, an index cannot be set.
      // https://webidl.spec.whatwg.org/#legacy-platform-object-set
      set(target, name, value, receiver) {
        if (index(name) !== undefined) return false;
        return Reflect.set(target, name, value, receiver);
      },
      // https://webidl.spec.whatwg.org/#legacy-platform-object-defineownproperty
      defineProperty(target, name, descriptor) {
        if (index(name) !== undefined) return false;
        if (typeof name === "string" && named.valueOf(name) !== null) return false;
        return Reflect.defineProperty(target, name, descriptor);
      },
      // https://webidl.spec.whatwg.org/#legacy-platform-object-delete
      deleteProperty(target, name) {
        const position = index(name);
        if (position !== undefined) return position >= controls().length;
        if (namedProperty(name) !== null) return false;
        return Reflect.deleteProperty(target, name);
      },
      // https://webidl.spec.whatwg.org/#legacy-platform-object-preventextensions
      preventExtensions() { return false; },
    });
  }

  bindings.legacyWrappers.set(bindings.interfaces.HTMLFormElement.prototype, formWrapper);
})
