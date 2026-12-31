// HTMLSelectElement: a `select` element, with its options, their selectedness
// (`Selectedness.js`), and its reflected attributes. Its wrapper is a legacy platform object
// whose indexed properties are its options, with the options collection's setter. Constraint
// validation (#3370), `labels`, `autocomplete`, and `showPicker()` are not here.
// https://html.spec.whatwg.org/multipage/form-elements.html#the-select-element
(function (native, bindings) {
  "use strict";

  const node = (object) => bindings.handle(object);
  const optionsCollections = new WeakMap();
  const selectedCollections = new WeakMap();

  class HTMLSelectElement extends bindings.interfaces.HTMLElement {
    constructor() { bindings.illegalConstructor(); }

    get form() { return bindings.wrap(bindings.formOwner(node(this))); }

    get name() { return native.getAttribute(node(this), "name") ?? ""; }
    set name(value) { native.setAttribute(node(this), "name", String(value)); }

    // https://html.spec.whatwg.org/multipage/form-elements.html#dom-select-size
    get size() {
      const match = /^[\t\n\f\r ]*\+?([0-9]+)/.exec(native.getAttribute(node(this), "size") ?? "");
      const size = match === null ? 0 : Number(match[1]);
      return size <= 2147483647 ? size : 0;
    }
    set size(value) {
      const size = Number(value) >>> 0;
      native.setAttribute(node(this), "size", String(size <= 2147483647 ? size : 0));
    }

    // https://html.spec.whatwg.org/multipage/form-elements.html#dom-select-type
    get type() { return this.multiple ? "select-multiple" : "select-one"; }

    // https://html.spec.whatwg.org/multipage/form-elements.html#dom-select-options
    get options() {
      if (!optionsCollections.has(this)) {
        optionsCollections.set(this, bindings.optionsCollection(node(this)));
      }
      return optionsCollections.get(this);
    }

    get length() { return bindings.optionsOf(node(this)).length; }
    set length(value) { bindings.setOptionCount(node(this), value); }

    item(index) { return bindings.wrap(bindings.optionsOf(node(this))[Number(index) >>> 0] ?? null); }
    namedItem(name) { return this.options.namedItem(name); }
    [Symbol.iterator]() { return bindings.optionsOf(node(this)).map(bindings.wrap).values(); }
    add(element, before = null) { bindings.addOption(node(this), element, before); }

    // With no argument, ChildNode's remove(); with one, the options collection's.
    remove(...index) {
      if (index.length === 0) {
        super.remove();
        return;
      }
      bindings.removeOptionAt(node(this), index[0]);
    }

    // https://html.spec.whatwg.org/multipage/form-elements.html#dom-select-selectedoptions
    get selectedOptions() {
      if (!selectedCollections.has(this)) {
        const select = node(this);
        selectedCollections.set(this, bindings.liveHTMLCollection(() => bindings.selectedOptions(select)));
      }
      return selectedCollections.get(this);
    }

    // https://html.spec.whatwg.org/multipage/form-elements.html#dom-select-selectedindex
    get selectedIndex() {
      const select = node(this);
      const selected = bindings.selectedOptions(select);
      return selected.length === 0 ? -1 : bindings.optionsOf(select).indexOf(selected[0]);
    }
    set selectedIndex(value) { bindings.selectIndex(node(this), Number(value) | 0); }

    // https://html.spec.whatwg.org/multipage/form-elements.html#dom-select-value
    get value() {
      const selected = bindings.selectedOptions(node(this));
      return selected.length === 0 ? "" : bindings.optionValue(selected[0]);
    }
    set value(value) { bindings.selectValue(node(this), String(value)); }
  }
  Object.defineProperty(HTMLSelectElement.prototype, Symbol.toStringTag, {
    value: "HTMLSelectElement", configurable: true
  });
  bindings.reflectBoolean(HTMLSelectElement.prototype, "disabled", "disabled");
  bindings.reflectBoolean(HTMLSelectElement.prototype, "multiple", "multiple");
  bindings.reflectBoolean(HTMLSelectElement.prototype, "required", "required");
  bindings.expose("HTMLSelectElement", HTMLSelectElement);

  // A select's wrapper: its options as indexed properties, set through the options
  // collection's setter.
  bindings.legacyWrappers.set(HTMLSelectElement.prototype, (target, select) => bindings.legacyProxy(
    target,
    () => bindings.optionsOf(select).map(bindings.wrap),
    null,
    (index, value) => bindings.setOptionAt(select, index, value)));
})
