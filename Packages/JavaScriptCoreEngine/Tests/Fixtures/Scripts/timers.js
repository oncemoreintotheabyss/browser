setTimeout((first, second) => console.log("timeout", first, second), 20, "a", "b");
const cleared = setTimeout(() => console.log("cleared timeout ran"), 5);
clearTimeout(cleared);
let ticks = 0;
const interval = setInterval(() => {
  ticks += 1;
  console.log("tick", ticks);
  if (ticks === 2) clearInterval(interval);
}, 10);
setTimeout("console.log('string handler')", 30);
window.addEventListener("error", (event) => console.log("reported", event.message));
setTimeout(() => { throw new Error("thrown in a timer"); }, 40);
queueMicrotask(() => console.log("microtask"));
console.log("ids", typeof cleared, cleared > 0);
