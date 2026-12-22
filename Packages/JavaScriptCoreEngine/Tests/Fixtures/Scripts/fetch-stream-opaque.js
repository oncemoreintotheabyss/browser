const controller = new AbortController();
fetch("opaque", { mode: "no-cors", signal: controller.signal }).then((response) => {
  console.log("opaque", response.type, response.body);
  globalThis.abortOpaque = () => controller.abort();
});
