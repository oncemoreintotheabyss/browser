const results = [
  navigator.sendBeacon("/one", new Uint8Array(65536)),
  navigator.sendBeacon("/two", ""),
  navigator.sendBeacon("/three", "x"),
];
let thrown = "";
try {
  navigator.sendBeacon("/stream", new ReadableStream());
} catch (error) {
  thrown = error.name;
}
console.log(results.join(" "), thrown);
window.sendAnother = () => console.log(navigator.sendBeacon("/four", "x"));
