const event = new HashChangeEvent("hashchange", { oldURL: "https://a.example/#x", newURL: "https://a.example/#y" });
const empty = new HashChangeEvent("hashchange");
console.log(event instanceof Event, String(event), event.type, event.oldURL, event.newURL,
  JSON.stringify(empty.oldURL), JSON.stringify(empty.newURL), empty.bubbles);
try { new HashChangeEvent(); } catch (error) { console.log(error.name); }
