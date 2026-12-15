const events = [];
const sync = new XMLHttpRequest();
sync.onreadystatechange = () => events.push(`readystatechange ${sync.readyState}`);
for (const type of ["loadstart", "progress", "load", "loadend"]) {
  sync.addEventListener(type, () => events.push(type));
}
sync.open("POST", "data.json", false);
sync.send(document);
console.log("sync", sync.readyState, sync.status, sync.responseText);
console.log(events.join(" | "));

console.log("enumerable", Object.keys(XMLHttpRequest.prototype).includes("send"));
