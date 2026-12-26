const guide = document.getElementById("guide");
console.log(guide instanceof HTMLAnchorElement, guide.href, `${guide}`);
console.log(
  guide.origin, guide.protocol, guide.host, guide.hostname, JSON.stringify(guide.port),
  guide.pathname, guide.search, guide.hash);

const region = document.getElementById("region");
console.log(
  region instanceof HTMLAreaElement, region.username, region.password, region.host,
  region.port, region.search, region.hash, `${region}`);

const placeholder = document.getElementById("placeholder");
console.log(JSON.stringify([
  placeholder.href, placeholder.origin, placeholder.protocol, placeholder.username,
  placeholder.host, placeholder.pathname, placeholder.search, placeholder.hash
]));

const broken = document.getElementById("broken");
console.log(JSON.stringify([broken.href, broken.protocol, broken.hostname, broken.origin]));
