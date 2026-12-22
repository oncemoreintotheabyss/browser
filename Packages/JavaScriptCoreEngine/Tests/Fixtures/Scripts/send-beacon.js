const thrown = (call) => {
  try {
    return String(call());
  } catch (error) {
    return error.name;
  }
};
console.log(
  thrown(() => navigator.sendBeacon("http://[::1")),
  thrown(() => navigator.sendBeacon("ftp://example.org/")),
  thrown(() => navigator.sendBeacon("beacon", new Uint8Array([1, 2]))),
  thrown(() => navigator.sendBeacon("/text", "hi")),
  thrown(() => navigator.sendBeacon("/big", new Uint8Array(65537))),
  navigator === globalThis.navigator,
  Object.prototype.toString.call(navigator),
  thrown(() => new Navigator())
);
