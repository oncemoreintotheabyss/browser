window.onhashchange = (event) => {
  console.log(`${event.type} ${event.constructor.name} ${event.isTrusted} ${event.bubbles} `
    + `${event.oldURL} ${event.newURL} ${location.href}`);
};
self.location = "#foo";
console.log(location.href, document.URL, history.length);
location.hash = "bar";
console.log(location.href, history.length);
location.hash = "#bar";
location.href = location.href;
console.log(location.href, history.length);
location.replace("#baz");
console.log(location.href, history.length, history.state);
location.assign("a.html?q#qux");
console.log(location.href, history.length);
try { location.assign("/elsewhere#foo"); } catch (error) { console.log(error.name, location.href); }
