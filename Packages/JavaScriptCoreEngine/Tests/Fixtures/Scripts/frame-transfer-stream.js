const frame = document.createElement("iframe");
document.body.appendChild(frame);
const child = frame.contentWindow;
const seen = [];
child.addEventListener("message", async ({ data }) => {
  seen.push(data instanceof child.ReadableStream);
  const { value } = await data.getReader().read();
  seen.push(value.text, Object.getPrototypeOf(value) === child.Object.prototype);
});
const stream = new ReadableStream({
  start(controller) { controller.enqueue({ text: "across" }); },
});
child.postMessage(stream, "*", [stream]);
window.report = () => console.log(seen.join(" "));
