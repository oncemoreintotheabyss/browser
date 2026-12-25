const descriptor = Object.getOwnPropertyDescriptor(Document.prototype, "cookie");
console.log(typeof descriptor.get, typeof descriptor.set, JSON.stringify(document.cookie));
document.cookie = "a=1; path=/";
document.cookie = { toString() { return "b=2"; } };
console.log(document.cookie);
const parsed = new DOMParser().parseFromString("<p>", "text/html");
parsed.cookie = "c=3";
console.log(JSON.stringify(parsed.cookie));
