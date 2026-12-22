// Event and CustomEvent.
// https://dom.spec.whatwg.org/#interface-event
// https://dom.spec.whatwg.org/#interface-customevent
(function (native, bindings) {
  "use strict";

  // Each event's state, which dispatch reads and changes, shared by every realm, so one realm
  // can dispatch another's event (#2282).
  const states = bindings.sharedWeakMap("eventStates");
  const state = (event) => {
    const found = states.get(event);
    if (found === undefined) throw new TypeError("Illegal invocation");
    return found;
  };
  bindings.eventState = state;
  // Whether `object` is an Event of any realm.
  bindings.isEvent = (object) => states.has(object);

  // An event the user agent fires, which a script cannot make: its isTrusted is true.
  // https://dom.spec.whatwg.org/#dom-event-istrusted
  bindings.trusted = (event) => {
    state(event).isTrusted = true;
    return event;
  };

  const phases = { NONE: 0, CAPTURING_PHASE: 1, AT_TARGET: 2, BUBBLING_PHASE: 3 };

  class Event {
    constructor(type, init = {}) {
      if (arguments.length === 0) throw new TypeError("Event needs a type");
      states.set(this, {
        type: String(type),
        bubbles: Boolean(init.bubbles),
        cancelable: Boolean(init.cancelable),
        composed: Boolean(init.composed),
        target: null,
        currentTarget: null,
        eventPhase: 0,
        path: [],
        canceled: false,
        stopPropagation: false,
        stopImmediatePropagation: false,
        dispatching: false,
        inPassiveListener: false,
        isTrusted: false,
        timeStamp: Date.now()
      });
    }

    get type() { return state(this).type; }
    get target() { return state(this).target; }
    get srcElement() { return state(this).target; }
    get currentTarget() { return state(this).currentTarget; }
    get eventPhase() { return state(this).eventPhase; }
    get bubbles() { return state(this).bubbles; }
    get cancelable() { return state(this).cancelable; }
    get composed() { return state(this).composed; }
    get defaultPrevented() { return state(this).canceled; }
    get isTrusted() { return state(this).isTrusted; }
    get timeStamp() { return state(this).timeStamp; }
    get cancelBubble() { return state(this).stopPropagation; }
    set cancelBubble(value) { if (value) state(this).stopPropagation = true; }
    get returnValue() { return !state(this).canceled; }
    set returnValue(value) { if (!value) this.preventDefault(); }

    composedPath() { return state(this).dispatching ? state(this).path.slice() : []; }
    stopPropagation() { state(this).stopPropagation = true; }
    stopImmediatePropagation() {
      state(this).stopPropagation = true;
      state(this).stopImmediatePropagation = true;
    }
    preventDefault() {
      const event = state(this);
      if (event.cancelable && !event.inPassiveListener) event.canceled = true;
    }

    // https://dom.spec.whatwg.org/#dom-event-initevent
    initEvent(type, bubbles = false, cancelable = false) {
      if (arguments.length === 0) throw new TypeError("initEvent() needs a type");
      const event = state(this);
      if (event.dispatching) return;
      // https://dom.spec.whatwg.org/#concept-event-initialize
      event.stopPropagation = false;
      event.stopImmediatePropagation = false;
      event.canceled = false;
      event.isTrusted = false;
      event.target = null;
      event.type = String(type);
      event.bubbles = Boolean(bubbles);
      event.cancelable = Boolean(cancelable);
    }
  }

  for (const [name, value] of Object.entries(phases)) {
    Object.defineProperty(Event, name, { value, enumerable: true });
    Object.defineProperty(Event.prototype, name, { value, enumerable: true });
  }

  class CustomEvent extends Event {
    #detail;

    constructor(type, init = {}) {
      super(type, init);
      this.#detail = init.detail ?? null;
    }

    get detail() { return this.#detail; }
  }

  // https://html.spec.whatwg.org/multipage/webappapis.html#errorevent
  class ErrorEvent extends Event {
    #init;

    constructor(type, init = {}) {
      super(type, init);
      this.#init = {
        message: String(init.message ?? ""),
        filename: String(init.filename ?? ""),
        lineno: init.lineno >>> 0,
        colno: init.colno >>> 0,
        error: init.error
      };
    }

    get message() { return this.#init.message; }
    get filename() { return this.#init.filename; }
    get lineno() { return this.#init.lineno; }
    get colno() { return this.#init.colno; }
    get error() { return this.#init.error; }
  }

  bindings.expose("Event", Event);
  bindings.expose("CustomEvent", CustomEvent);
  bindings.expose("ErrorEvent", ErrorEvent);
})
