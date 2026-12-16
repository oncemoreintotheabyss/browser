console.log([
  location.href, location.origin, location.protocol, location.host, location.hostname,
  location.port, location.pathname, location.search, location.hash
].join(" "));
console.log(String(location), location === window.location, location instanceof Location,
  Object.prototype.toString.call(location));
const names = [];
for (const attempt of [
  () => { location.href = "/other"; },
  () => { location.hash = "#x"; },
  () => { window.location = "/other"; },
  () => location.assign("/other"),
  () => location.replace("/other"),
  () => location.reload()
]) {
  try { attempt(); names.push("none"); } catch (error) { names.push(error.name); }
}
console.log(names.join(" "), location.href);
try { new Location(); } catch (error) { console.log(error.name); }
