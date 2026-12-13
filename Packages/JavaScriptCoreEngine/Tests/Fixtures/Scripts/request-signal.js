const controller = new AbortController();
const request = new Request("a", { signal: controller.signal });
const copy = request.clone();
console.log(request.signal.aborted, request.signal instanceof AbortSignal,
  request.signal === controller.signal);

controller.abort("why");
let error = "none";
try {
  new Request("a", { signal: {} });
} catch (thrown) {
  error = thrown.constructor.name;
}
console.log(request.signal.aborted, copy.signal.aborted, new Request(request).signal.reason, error);
