fetch("data.json", {
  method: "POST", body: "hi", headers: { "X-A": "1" }, mode: "same-origin", redirect: "manual",
}).then((response) => {
  console.log(response.status, response.statusText, response.type, response.url, response.redirected,
    response.headers.get("content-type"), String(response));
  return response.json();
}).then((data) => console.log("json", data.answer, data.name));

fetch("missing", { method: "PUT", body: new Uint8Array([0, 200, 255]) })
  .catch((error) => console.log("network", error.constructor.name));

fetch("x", { method: "TRACE" }).catch((error) => console.log("invalid", error.constructor.name));

const controller = new AbortController();
fetch("slow", { signal: controller.signal })
  .then(() => console.log("slow answered"), (error) => console.log("aborted", error.name));
controller.abort();

const upload = new ReadableStream({
  start(streamController) {
    streamController.enqueue(new Uint8Array([7, 8]));
    streamController.close();
  },
});
fetch("upload", { method: "POST", body: upload, duplex: "half" });
