const message = new MessageEvent("message", { data: 1, origin: "https://example.org", lastEventId: "7" });
console.log(String(message), message.data, message.origin, message.lastEventId, message.source, message.ports.length);
const source = new EventSource("stream");
console.log(String(source), source.url, source.readyState, source.withCredentials, EventSource.CLOSED);
source.close();
console.log(source.readyState);
try {
  new EventSource("https://exa mple.org/");
} catch (error) {
  console.log(error.name);
}
