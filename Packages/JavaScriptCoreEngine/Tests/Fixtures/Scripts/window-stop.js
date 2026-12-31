// A request of each kind in flight as the window stops, and one that has already ended.
const log = (name) => (value) => console.log(name, value.name ?? value);
fetch("done.txt").then((response) => response.text()).then(log("done"), log("done"));
fetch("waiting.txt").then(log("waiting"), log("waiting"));
fetch("reading.txt").then((response) => response.text()).then(log("reading"), log("reading"));
function request(url) {
  const xhr = new XMLHttpRequest();
  xhr.open("GET", url);
  for (const type of ["readystatechange", "error", "abort", "loadend"]) {
    xhr.addEventListener(type, () => console.log(url, type, xhr.readyState));
  }
  xhr.send();
  return xhr;
}
request("stopped");
const reopened = request("reopened");
const source = new EventSource("stream");
source.onerror = () => console.log("stream error", source.readyState);
