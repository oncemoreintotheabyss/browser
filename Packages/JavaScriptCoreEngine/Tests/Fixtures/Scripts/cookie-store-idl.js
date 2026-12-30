const { get, getAll, set, delete: remove } = CookieStore.prototype;
console.log("lengths", get.length, getAll.length, set.length, remove.length);

const getter = Object.getOwnPropertyDescriptor(window, "cookieStore").get;
try {
  getter.call({});
} catch (error) {
  console.log("getter", getter.name, error.name);
}
console.log("getter without a receiver", getter.call(undefined) === cookieStore);

for (const method of [get, getAll, set, remove]) {
  method.call({}, "a", "b").catch((error) => console.log(method.name, "rejects", error.name));
}
