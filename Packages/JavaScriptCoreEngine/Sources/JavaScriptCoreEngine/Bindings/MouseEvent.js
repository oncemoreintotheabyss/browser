// MouseEvent, with the modifier keys of EventModifierInit and CSSOM View's coordinates. With no
// layout and no scrolling, the page coordinates are the client ones, and an offset is taken
// from the viewport.
// https://w3c.github.io/uievents/#interface-mouseevent
// https://drafts.csswg.org/cssom-view/#extensions-to-the-mouseevent-interface
(function (native, bindings) {
  "use strict";

  // https://webidl.spec.whatwg.org/#js-double
  const toDouble = (value, member) => {
    const number = Number(value);
    if (!Number.isFinite(number)) throw new TypeError(`${member} is not a finite number`);
    return number;
  };

  // https://webidl.spec.whatwg.org/#js-short
  const toShort = (value) => (bindings.toLong(value) << 16) >> 16;
  // https://webidl.spec.whatwg.org/#js-unsigned-short
  const toUnsignedShort = (value) => bindings.toLong(value) & 0xffff;

  // An `EventTarget?` member.
  const toEventTargetOrNull = (value) => {
    if (value === undefined || value === null) return null;
    if (bindings.isWindow(value) || value instanceof bindings.interfaces.EventTarget) return value;
    throw new TypeError("relatedTarget is not an EventTarget");
  };

  // The keys EventModifierInit names, by the key getModifierState() takes.
  // https://w3c.github.io/uievents/#dictdef-eventmodifierinit
  const modifiers = {
    Alt: "altKey",
    AltGraph: "modifierAltGraph",
    CapsLock: "modifierCapsLock",
    Control: "ctrlKey",
    Fn: "modifierFn",
    FnLock: "modifierFnLock",
    Hyper: "modifierHyper",
    Meta: "metaKey",
    NumLock: "modifierNumLock",
    ScrollLock: "modifierScrollLock",
    Shift: "shiftKey",
    Super: "modifierSuper",
    Symbol: "modifierSymbol",
    SymbolLock: "modifierSymbolLock",
  };

  const coordinates = ["screenX", "screenY", "clientX", "clientY", "movementX", "movementY"];

  const states = new WeakMap();
  const state = (event) => {
    const found = states.get(event);
    if (found === undefined) throw new TypeError("Illegal invocation");
    return found;
  };

  class MouseEvent extends bindings.interfaces.UIEvent {
    constructor(type, init = undefined) {
      if (arguments.length === 0) throw new TypeError("MouseEvent needs a type");
      const options = init ?? {};
      super(type, options);
      const own = { keys: {} };
      for (const member of Object.values(modifiers)) own.keys[member] = Boolean(options[member]);
      for (const member of coordinates) own[member] = toDouble(options[member] ?? 0, member);
      own.button = toShort(options.button ?? 0);
      own.buttons = toUnsignedShort(options.buttons ?? 0);
      own.relatedTarget = toEventTargetOrNull(options.relatedTarget);
      states.set(this, own);
    }

    get screenX() { return state(this).screenX; }
    get screenY() { return state(this).screenY; }
    get clientX() { return state(this).clientX; }
    get clientY() { return state(this).clientY; }
    get x() { return state(this).clientX; }
    get y() { return state(this).clientY; }
    get pageX() { return state(this).clientX; }
    get pageY() { return state(this).clientY; }
    get offsetX() { return state(this).clientX; }
    get offsetY() { return state(this).clientY; }
    get layerX() { return state(this).clientX; }
    get layerY() { return state(this).clientY; }
    get movementX() { return state(this).movementX; }
    get movementY() { return state(this).movementY; }
    get ctrlKey() { return state(this).keys.ctrlKey; }
    get shiftKey() { return state(this).keys.shiftKey; }
    get altKey() { return state(this).keys.altKey; }
    get metaKey() { return state(this).keys.metaKey; }
    get button() { return state(this).button; }
    get buttons() { return state(this).buttons; }
    get relatedTarget() { return state(this).relatedTarget; }

    // https://w3c.github.io/uievents/#dom-mouseevent-getmodifierstate
    getModifierState(keyArg) {
      if (arguments.length === 0) throw new TypeError("getModifierState() needs a key");
      const member = modifiers[String(keyArg)];
      return member === undefined ? false : state(this).keys[member];
    }

    // https://w3c.github.io/uievents/#dom-mouseevent-initmouseevent
    initMouseEvent(type, bubbles = false, cancelable = false, view = null, detail = 0,
      screenX = 0, screenY = 0, clientX = 0, clientY = 0, ctrlKey = false, altKey = false,
      shiftKey = false, metaKey = false, button = 0, relatedTarget = null) {
      if (arguments.length === 0) throw new TypeError("initMouseEvent() needs a type");
      const own = state(this);
      if (bindings.eventState(this).dispatching) return;
      this.initUIEvent(type, bubbles, cancelable, view, detail);
      own.screenX = bindings.toLong(screenX);
      own.screenY = bindings.toLong(screenY);
      own.clientX = bindings.toLong(clientX);
      own.clientY = bindings.toLong(clientY);
      own.keys.ctrlKey = Boolean(ctrlKey);
      own.keys.altKey = Boolean(altKey);
      own.keys.shiftKey = Boolean(shiftKey);
      own.keys.metaKey = Boolean(metaKey);
      own.button = toShort(button);
      own.relatedTarget = toEventTargetOrNull(relatedTarget);
    }
  }
  Object.defineProperty(MouseEvent.prototype, Symbol.toStringTag, { value: "MouseEvent", configurable: true });

  bindings.expose("MouseEvent", MouseEvent);
})
