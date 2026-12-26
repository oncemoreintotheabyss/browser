// HTMLOptionsCollection: a select's options, live, with its indexed setter, `length` setter,
// `add()`, `remove()`, and `selectedIndex`, which the select's own members act through.
// https://html.spec.whatwg.org/multipage/common-dom-interfaces.html#htmloptionscollection
(function (native, bindings) {
  "use strict";

  const selects = new WeakMap();
  const selectOf = (collection) => {
    const select = selects.get(collection);
    if (select === undefined) throw new TypeError("Illegal invocation");
    return select;
  };

  // Web IDL's `long`, as far as option indices need it.
  const toLong = (value) => Number(value) | 0;

  // https://html.spec.whatwg.org/multipage/common-dom-interfaces.html#append-new-option-elements
  function appendNewOptions(select, count) {
    const wrapper = bindings.wrap(select);
    const fragment = wrapper.ownerDocument.createDocumentFragment();
    for (let made = 0; made < count; made += 1) fragment.append(wrapper.ownerDocument.createElement("option"));
    wrapper.append(fragment);
  }

  // https://html.spec.whatwg.org/multipage/common-dom-interfaces.html#dom-htmloptionscollection-remove
  bindings.removeOptionAt = function (select, index) {
    const option = bindings.optionsOf(select)[toLong(index)];
    if (option !== undefined) bindings.wrap(option).remove();
  };

  // https://html.spec.whatwg.org/multipage/common-dom-interfaces.html#dom-htmloptionscollection-setter
  bindings.setOptionAt = function (select, index, value) {
    if (value === null || value === undefined) {
      bindings.removeOptionAt(select, index);
      return;
    }
    if (!(value instanceof bindings.interfaces.HTMLOptionElement)) {
      throw new TypeError("The value is not an HTMLOptionElement");
    }
    const options = bindings.optionsOf(select);
    const delta = index - options.length;
    if (delta > 0) appendNewOptions(select, delta);
    if (delta >= 0) bindings.wrap(select).append(value);
    else bindings.wrap(options[index]).replaceWith(value);
  };

  // https://html.spec.whatwg.org/multipage/common-dom-interfaces.html#dom-htmloptionscollection-length
  bindings.setOptionCount = function (select, value) {
    const count = Number(value) >>> 0;
    const options = bindings.optionsOf(select);
    if (count > options.length) {
      if (count > 100000) return;
      appendNewOptions(select, count - options.length);
    }
    for (const option of options.slice(count)) bindings.wrap(option).remove();
  };

  // https://html.spec.whatwg.org/multipage/common-dom-interfaces.html#dom-htmloptionscollection-add
  bindings.addOption = function (select, element, before = null) {
    const { HTMLElement, HTMLOptGroupElement, HTMLOptionElement } = bindings.interfaces;
    if (!(element instanceof HTMLOptionElement || element instanceof HTMLOptGroupElement)) {
      throw new TypeError("The element is not an HTMLOptionElement or HTMLOptGroupElement");
    }
    const wrapper = bindings.wrap(select);
    if (element.contains(wrapper)) {
      throw bindings.makeDOMException("HierarchyRequestError", "The element is an ancestor of the select");
    }
    let reference = null;
    if (before instanceof HTMLElement) {
      if (before === wrapper || !wrapper.contains(before)) {
        throw bindings.makeDOMException("NotFoundError", "The reference is not in the select");
      }
      if (before === element) return;
      reference = before;
    } else if (before !== null && before !== undefined) {
      const option = bindings.optionsOf(select)[toLong(before)];
      reference = option === undefined ? null : bindings.wrap(option);
    }
    const parent = reference === null ? wrapper : reference.parentNode;
    parent.insertBefore(element, reference);
  };

  class HTMLOptionsCollection extends bindings.interfaces.HTMLCollection {
    constructor() { bindings.illegalConstructor(); }

    get length() { return bindings.optionsOf(selectOf(this)).length; }
    set length(value) { bindings.setOptionCount(selectOf(this), value); }

    add(element, before = null) { bindings.addOption(selectOf(this), element, before); }
    remove(index) { bindings.removeOptionAt(selectOf(this), index); }

    get selectedIndex() { return bindings.wrap(selectOf(this)).selectedIndex; }
    set selectedIndex(value) { bindings.selectIndex(selectOf(this), toLong(value)); }
  }
  Object.defineProperty(HTMLOptionsCollection.prototype, Symbol.toStringTag, {
    value: "HTMLOptionsCollection", configurable: true
  });

  // The `options` of the select with this handle.
  bindings.optionsCollection = function (select) {
    const collection = bindings.legacyCollection(
      HTMLOptionsCollection.prototype,
      () => bindings.optionsOf(select).map(bindings.wrap),
      bindings.htmlCollectionNamedItem,
      (index, value) => bindings.setOptionAt(select, index, value));
    selects.set(collection, select);
    return collection;
  };
  bindings.expose("HTMLOptionsCollection", HTMLOptionsCollection);
})
