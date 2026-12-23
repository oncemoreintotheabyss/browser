const thrown = (call) => {
  try {
    call();
    return "opened";
  } catch (error) {
    return error.name;
  }
};
console.log(
  thrown(() => open("http://[::1")),
  open.length,
  typeof Object.getOwnPropertyDescriptor(globalThis, "open").value,
  opener,
  closed
);

const popup = open();
console.log(
  popup.opener === window, popup.location.href, popup.closed,
  popup === popup.window, popup.parent === popup, popup.top === popup
);
popup.close();
close();
console.log(popup.closed, closed);
