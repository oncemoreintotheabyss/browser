const names = [];
for (const attempt of [
  () => { location.href = "https://exa mple.org/"; },
  () => { window.location = "http://[::1"; },
  () => location.assign("https://exa mple.org/"),
  () => location.replace("https://exa mple.org/")
]) {
  try { attempt(); names.push("none"); } catch (error) { names.push(error.name); }
}
console.log(names.join(" "), location.href);
