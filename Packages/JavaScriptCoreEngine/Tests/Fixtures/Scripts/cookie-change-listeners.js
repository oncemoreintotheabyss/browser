cookieStore.onchange = function (event) {
  console.log("handler", String(event), event.type, event.isTrusted, event.target === cookieStore, this === cookieStore);
  console.log("changed", JSON.stringify(event.changed), "deleted", JSON.stringify(event.deleted));
  console.log("frozen", Object.isFrozen(event.changed), Object.isFrozen(event.deleted),
    "same", event.changed === event.changed, event.deleted === event.deleted,
    "value", "value" in event.deleted[0]);
  Promise.resolve().then(() => console.log("after the handler"));
};
cookieStore.addEventListener("change", (event) => console.log("listener", event.type));
