const defaults = new CookieChangeEvent("change");
console.log("defaults", defaults.type, JSON.stringify(defaults.changed), JSON.stringify(defaults.deleted),
  defaults.bubbles, defaults.isTrusted);
const lists = new CookieChangeEvent("change", {
  bubbles: true, changed: [{ name: "a", value: 1, other: 2 }, { name: "b" }], deleted: new Set([{ value: "\uD800" }]),
});
console.log("lists", JSON.stringify(lists.changed), JSON.stringify(lists.deleted), lists.bubbles);

function attempt(what, body) {
  try {
    body();
    console.log(what, "no exception");
  } catch (error) {
    console.log(what, error.name);
  }
}
attempt("no type", () => new CookieChangeEvent());
attempt("null list", () => new CookieChangeEvent("change", { changed: null }));
attempt("string list", () => new CookieChangeEvent("change", { deleted: "a" }));
attempt("string item", () => new CookieChangeEvent("change", { changed: ["a"] }));
attempt("getter", () => CookieChangeEvent.prototype.changed);
