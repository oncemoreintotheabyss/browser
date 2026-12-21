# The global's class prototype holds Window.prototype

(#2035.)
A realm's global is made from a JavaScriptCore class named `Window` (`WindowGlobal.makeContext`), in the engine's `JSVirtualMachine`'s context group.
A global made with a class has the class's prototype object under it, and `Window.js` puts `Window.prototype`, which inherits `EventTarget.prototype`, under that object, so the window is an instance of `Window` and `EventTarget`.
The global itself is an immutable prototype exotic object: `Object.setPrototypeOf()` throws and the C API's `JSObjectSetPrototype()` does nothing, so neither can put `Window.prototype` directly under it.
The class's prototype object sits where HTML has the named properties object; it is empty.
Rejected: a `Symbol.hasInstance` on `Window`, which Web IDL interface objects do not have, and leaving `Window` out, which makes idlharness.js see no `Window` global and test every `[Exposed=Window]` member as absent.
