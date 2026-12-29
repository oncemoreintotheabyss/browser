const names = [];
for (const attempt of [
  () => history.pushState(null, "", "https://other.example/a"),
  () => history.pushState(null, "", "http://example.org/a"),
  () => history.replaceState(null, "", "https://example.org:8443/a"),
  () => history.pushState(null, "", "https://user@example.org/a"),
  () => history.pushState(null, "", "https://[/"),
  () => history.pushState(() => {}, ""),
  () => history.pushState(null)
]) {
  try { attempt(); names.push("none"); } catch (error) { names.push(error.name); }
}
console.log(names.join(" "), location.href, history.length);
