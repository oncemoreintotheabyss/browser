const log = [];
const xhr = new XMLHttpRequest();
console.log("unsent", xhr.readyState, xhr.status, JSON.stringify(xhr.responseText), String(xhr.upload));
xhr.onreadystatechange = () => log.push(`readystatechange ${xhr.readyState}`);
for (const type of ["loadstart", "progress", "load", "loadend", "error", "abort"]) {
  xhr.addEventListener(type, (event) => log.push(`${type} ${event.loaded} ${event.total} ${event.lengthComputable}`));
}
xhr.open("post", "data.json");
xhr.setRequestHeader("X-A", "1");
xhr.setRequestHeader("x-a", "2");
xhr.setRequestHeader("Cookie", "dropped");
xhr.send("hi");
xhr.onload = () => {
  console.log(log.join(" | "));
  console.log("done", xhr.status, xhr.statusText, xhr.responseURL, xhr.getResponseHeader("content-type"));
  console.log(JSON.stringify(xhr.getAllResponseHeaders()));
  console.log("text", xhr.responseText);
};

for (const [method, url] of [["TRACE", "x"], ["G E T", "x"], ["GET", "http://["]]) {
  try {
    new XMLHttpRequest().open(method, url);
  } catch (error) {
    console.log("open", error.name);
  }
}

const json = new XMLHttpRequest();
json.open("GET", "data.json");
json.responseType = "json";
json.onload = () => console.log("json", json.response.answer, json.responseType);
json.send("ignored");

const failing = new XMLHttpRequest();
failing.open("GET", "missing");
failing.onerror = (event) => console.log("error", event.type, failing.readyState, failing.status);
failing.send();

const aborted = new XMLHttpRequest();
aborted.open("GET", "slow");
aborted.onabort = () => console.log("abort", aborted.readyState);
aborted.send();
aborted.abort();
console.log("after abort", aborted.readyState);

const timed = new XMLHttpRequest();
timed.open("GET", "slow");
timed.timeout = 5;
timed.ontimeout = (event) => console.log("timeout", event.constructor.name, timed.readyState);
timed.send();

const sync = new XMLHttpRequest();
sync.open("GET", "data.json", false);
try {
  sync.send();
} catch (error) {
  console.log("sync", error.name, sync.readyState);
}
console.log("progress", new ProgressEvent("p", { loaded: 1.5, total: -2 }).loaded);
