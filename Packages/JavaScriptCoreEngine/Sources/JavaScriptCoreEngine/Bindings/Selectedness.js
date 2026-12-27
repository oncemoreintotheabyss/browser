// The selectedness and dirtiness of `option` elements, and a select element's selectedness
// setting algorithm. The DOM keeps neither, so they are kept here by handle: an option no
// script has asked about is selected as its `selected` attribute says. The bindings are not
// told of the parser's mutations, so the steps HTML runs when an option is inserted or
// removed, or its `selected` attribute changes, run instead before a select's options are
// read, for what changed since the last read (see Decisions).
// https://html.spec.whatwg.org/multipage/form-elements.html#concept-option-selectedness
// https://html.spec.whatwg.org/multipage/form-elements.html#selectedness-setting-algorithm
(function (native, bindings) {
  "use strict";

  const html = "http://www.w3.org/1999/xhtml";
  const isHTML = (handle, name) => native.namespaceURI(handle) === html && native.localName(handle) === name;

  // https://html.spec.whatwg.org/multipage/form-elements.html#concept-select-option-list
  bindings.optionsOf = function (select) {
    const options = [];
    for (const child of native.children(select)) {
      if (isHTML(child, "option")) options.push(child);
      else if (isHTML(child, "optgroup")) options.push(...native.children(child).filter((option) => isHTML(option, "option")));
    }
    return options;
  };

  // The select whose list of options holds `option`, or null.
  bindings.selectOf = function (option) {
    let parent = native.parent(option);
    if (parent !== null && isHTML(parent, "optgroup")) parent = native.parent(parent);
    return parent !== null && isHTML(parent, "select") ? parent : null;
  };

  // https://html.spec.whatwg.org/multipage/form-elements.html#concept-option-disabled
  bindings.isOptionDisabled = function (option) {
    if (native.hasAttribute(option, "disabled")) return true;
    const parent = native.parent(option);
    return parent !== null && isHTML(parent, "optgroup") && native.hasAttribute(parent, "disabled");
  };

  // Each option's state once known: its selectedness, its dirtiness, and whether it had a
  // `selected` attribute when last looked at.
  const states = new Map();
  // Each select's list of options at the last look.
  const known = new Map();

  function stateOf(option) {
    let state = states.get(option);
    if (state === undefined) {
      const selected = native.hasAttribute(option, "selected");
      state = { selectedness: selected, dirty: false, attribute: selected };
      states.set(option, state);
    }
    return state;
  }

  // The `selected` attribute's change steps for an option that is not dirty; true when they
  // set its selectedness to true.
  function followAttribute(option) {
    const state = stateOf(option);
    const attribute = native.hasAttribute(option, "selected");
    if (attribute === state.attribute) return false;
    state.attribute = attribute;
    if (state.dirty) return false;
    state.selectedness = attribute;
    return attribute;
  }

  const isMultiple = (select) => native.hasAttribute(select, "multiple");

  // https://html.spec.whatwg.org/multipage/form-elements.html#concept-select-size
  bindings.displaySize = function (select) {
    const match = /^[\t\n\f\r ]*\+?([0-9]+)/.exec(native.getAttribute(select, "size") ?? "");
    if (match !== null) return Number(match[1]);
    return isMultiple(select) ? 4 : 1;
  };

  // In a select without `multiple`, an option set to selected leaves the others unselected.
  function selectAlone(options, chosen) {
    for (const option of options) {
      if (option !== chosen) stateOf(option).selectedness = false;
    }
  }

  // https://html.spec.whatwg.org/multipage/form-elements.html#selectedness-setting-algorithm
  function settle(select, options) {
    if (isMultiple(select)) return;
    const selected = options.filter((option) => stateOf(option).selectedness);
    if (bindings.displaySize(select) === 1 && selected.length === 0) {
      const first = options.find((option) => !bindings.isOptionDisabled(option));
      if (first !== undefined) stateOf(first).selectedness = true;
      return;
    }
    for (const option of selected.slice(0, -1)) stateOf(option).selectedness = false;
  }

  // Runs the steps for what changed in `select`'s options since the last look, and gives them.
  function sync(select) {
    const options = bindings.optionsOf(select);
    const before = known.get(select) ?? [];
    const previous = new Set(before);
    const changed = options.length !== before.length || options.some((option, index) => option !== before[index]);
    for (const option of options) {
      const inserted = !previous.has(option);
      const turnedOn = followAttribute(option);
      if (!isMultiple(select) && (turnedOn || (inserted && stateOf(option).selectedness))) {
        selectAlone(options, option);
      }
    }
    known.set(select, options);
    if (changed) settle(select, options);
    return options;
  }

  bindings.isSelected = function (option) {
    const select = bindings.selectOf(option);
    if (select === null) followAttribute(option);
    else sync(select);
    return stateOf(option).selectedness;
  };

  // https://html.spec.whatwg.org/multipage/form-elements.html#dom-option-selected
  bindings.setOptionSelected = function (option, selected) {
    const select = bindings.selectOf(option);
    const options = select === null ? [] : sync(select);
    const state = stateOf(option);
    state.selectedness = selected;
    state.dirty = true;
    if (select === null) return;
    if (selected && !isMultiple(select)) selectAlone(options, option);
    settle(select, options);
  };

  // Each option back to its `selected` attribute and not dirty, then the selectedness setting
  // algorithm.
  // https://html.spec.whatwg.org/multipage/form-elements.html#the-select-element:concept-form-reset-control
  bindings.resetSelect = function (select) {
    const options = sync(select);
    for (const option of options) {
      const attribute = native.hasAttribute(option, "selected");
      Object.assign(stateOf(option), { selectedness: attribute, dirty: false, attribute });
    }
    settle(select, options);
  };

  // A new option's selectedness, as `new Option()` sets it, apart from its attribute.
  bindings.initializeSelectedness = (option, selected) => { stateOf(option).selectedness = selected; };

  bindings.selectedOptions = (select) => sync(select).filter((option) => stateOf(option).selectedness);

  // Leaves only the option at `index` selected, and dirty, as `selectedIndex`'s setter does.
  // https://html.spec.whatwg.org/multipage/form-elements.html#dom-select-selectedindex
  bindings.selectIndex = function (select, index) {
    const options = sync(select);
    for (const option of options) stateOf(option).selectedness = false;
    const chosen = options[index];
    if (chosen === undefined) return;
    Object.assign(stateOf(chosen), { selectedness: true, dirty: true });
  };

  // Leaves only the first option whose value is `value` selected, and dirty.
  // https://html.spec.whatwg.org/multipage/form-elements.html#dom-select-value
  bindings.selectValue = function (select, value) {
    const options = sync(select);
    for (const option of options) stateOf(option).selectedness = false;
    const chosen = options.find((option) => bindings.optionValue(option) === value);
    if (chosen === undefined) return;
    Object.assign(stateOf(chosen), { selectedness: true, dirty: true });
  };
})
