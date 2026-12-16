const name = (error) => error.name;

console.log(typeof cookieStore, String(cookieStore), cookieStore === window.cookieStore,
  cookieStore instanceof EventTarget, typeof CookieStore);
try {
  new CookieStore();
} catch (error) {
  console.log("constructor", name(error));
}

(async () => {
  await cookieStore.set("a", "1");
  await cookieStore.set({ name: "b", value: "2", expires: new Date(5000), domain: "example.org",
    path: "/dir", sameSite: "lax", partitioned: 1 });
  await cookieStore.set({ name: "c", value: "\uD800", maxAge: 2.9 });
  console.log("get", JSON.stringify(await cookieStore.get("a")), await cookieStore.get("missing"));
  console.log("get options", JSON.stringify(await cookieStore.get({ name: "b", url: "page.html" })));
  console.log("getAll", JSON.stringify(await cookieStore.getAll()));
  await cookieStore.delete("a");
  await cookieStore.delete({ name: "b", path: "/dir" });
  await cookieStore.set({ name: "", value: "rejected" }).catch((error) => console.log("set", name(error), error.message));
  await cookieStore.delete("secret").catch((error) => console.log("delete", name(error)));
  await cookieStore.set({ value: "no name" }).catch((error) => console.log("required", name(error)));
  await cookieStore.set({ name: "x", value: "y", sameSite: "sometimes" }).catch((error) => console.log("enum", name(error)));
  await cookieStore.set({ name: "x", value: "y", expires: NaN }).catch((error) => console.log("double", name(error)));
  await cookieStore.set("only a name").catch((error) => console.log("one string", name(error)));
  await cookieStore.set().catch((error) => console.log("no arguments", name(error)));
  cookieStore.onchange = () => {};
  console.log("onchange", typeof cookieStore.onchange);
})();
