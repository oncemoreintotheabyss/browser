const seen = [];
const controller = new AbortController();
controller.signal.addEventListener("abort", (event) => seen.push(`abort ${event.isTrusted}`));
controller.abort();
const target = new EventTarget();
target.addEventListener("made", (event) => seen.push(`made ${event.isTrusted}`));
target.dispatchEvent(new Event("made"));
const reader = new FileReader();
reader.onloadend = (event) => {
  seen.push(`loadend ${event.isTrusted}`);
  console.log(seen.join(", "));
};
reader.readAsText(new Blob(["hi"]));
