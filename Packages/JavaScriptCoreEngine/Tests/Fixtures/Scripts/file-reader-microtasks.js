const order = [];
const reader = new FileReader();
reader.addEventListener("load", () => {
  order.push("load");
  queueMicrotask(() => order.push("microtask after load"));
});
reader.addEventListener("load", () => order.push("second load listener"));
reader.addEventListener("loadend", () => {
  order.push("loadend");
  console.log(order.join(", "));
});
reader.readAsText(new Blob(["hi"]));
