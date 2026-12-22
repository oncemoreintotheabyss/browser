const thrown = (call) => {
  try {
    return String(call());
  } catch (error) {
    return error.name;
  }
};
console.log(
  thrown(() => open("http://[::1")),
  thrown(() => open("https://example.org/")),
  thrown(() => open("relative/path", "_self")),
  thrown(() => open()),
  open.length,
  typeof Object.getOwnPropertyDescriptor(globalThis, "open").value
);
