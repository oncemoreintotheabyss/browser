const failure = (() => {
  try {
    new Window();
    return "none";
  } catch (error) {
    return error.constructor.name;
  }
})();
console.log(
  String(window),
  window instanceof Window,
  window instanceof EventTarget,
  Object.getPrototypeOf(Window.prototype) === EventTarget.prototype,
  Object.getOwnPropertyDescriptor(globalThis, "Window").enumerable,
  failure,
);
