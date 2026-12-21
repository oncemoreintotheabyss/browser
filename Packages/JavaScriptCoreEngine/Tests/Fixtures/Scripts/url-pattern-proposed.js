const general = new URLPattern({ pathname: "/foo/:id" });
const fixed = new URLPattern({ pathname: "/foo/bar" });
console.log(
  URLPattern.compareComponent("pathname", fixed, general),
  URLPattern.compareComponent("pathname", general, fixed),
  URLPattern.compareComponent("pathname", { pathname: "/a" }, "https://example.com/a"),
);
console.log(general.generate("pathname", { id: "🍅" }));
const failures = [
  () => general.generate("invalid", {}),
  () => URLPattern.compareComponent("invalid", fixed, general),
].map((call) => {
  try {
    call();
    return "none";
  } catch (error) {
    return error.constructor.name;
  }
});
console.log(failures.join(" "));
