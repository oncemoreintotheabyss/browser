const url = new URL("../b?c=1#d", "https://user:pass@Example.org:8080/a/z");
console.log(url.href, url.origin, url.protocol, url.username, url.password, url.host,
  url.hostname, url.port, url.pathname, url.search, url.hash);

url.protocol = "http";
url.username = "";
url.password = "";
url.hostname = "example.com";
url.port = "80";
url.pathname = "/p q";
url.search = "x=1";
url.hash = "h";
console.log(String(url), url.host, JSON.stringify(url));

url.href = "https://example.net/";
console.log(url.href, url.toJSON(), Object.prototype.toString.call(url));

console.log(URL.canParse("https://a/"), URL.canParse("a"), URL.canParse("a", "https://b/"),
  URL.parse("a", "https://b/c").href, URL.parse("a"), URL.parse("https://a/") !== URL.parse("https://a/"));

const errors = [];
for (const attempt of [
  () => new URL("a"),
  () => new URL("https://a/", "b"),
  () => new URL(),
  () => { url.href = "b"; },
  () => Object.getOwnPropertyDescriptor(URL.prototype, "href").get.call({}),
]) {
  try {
    attempt();
    errors.push("none");
  } catch (error) {
    errors.push(error.constructor.name);
  }
}
console.log(errors.join(" "), url.href);
console.log(new URL("https://a/\uD800").pathname, typeof webkitURL === "function" && webkitURL === URL);
