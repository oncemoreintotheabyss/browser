// A beacon the page blocks as mixed content is not queued, and sendBeacon() says so.
const blocked = navigator.sendBeacon("http://example.org/beacon");
const sent = navigator.sendBeacon("https://example.org/beacon");
console.log(`${blocked} ${sent}`);
