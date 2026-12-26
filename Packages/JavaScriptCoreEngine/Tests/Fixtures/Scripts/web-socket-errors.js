const errorName = (body) => {
  try {
    body();
    return "none";
  } catch (error) {
    return error.name;
  }
};

console.log(
  errorName(() => new WebSocket()),
  errorName(() => new WebSocket("ftp://echo.example/")),
  errorName(() => new WebSocket("ws://echo.example/#fragment")),
  errorName(() => new WebSocket("ws://echo.example/", ["a", "a"])),
  errorName(() => new WebSocket("ws://echo.example/", "a b")),
);

const connecting = new WebSocket("ws://echo.example/");
console.log(
  errorName(() => connecting.send("x")),
  errorName(() => connecting.close(1001)),
  errorName(() => connecting.close(1000, "x".repeat(124))),
);

document.addEventListener("securitypolicyviolation", (event) => {
  console.log("violation", event.effectiveDirective, event.blockedURI);
});
const blocked = new WebSocket("ws://blocked/");
blocked.onerror = () => console.log("error", blocked.readyState);
blocked.onclose = (event) => console.log("close", event.code, event.wasClean, blocked.readyState);
