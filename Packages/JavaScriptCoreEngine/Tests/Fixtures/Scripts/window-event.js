const target = document.body;
const seen = [];
target.addEventListener("ping", (event) => {
  seen.push(window.event === event);
  target.dispatchEvent(new Event("pong"));
  seen.push(window.event === event);
});
target.addEventListener("pong", (event) => seen.push(window.event === event));
target.dispatchEvent(new Event("ping"));
console.log(JSON.stringify(seen), window.event);

event = "replaced";
console.log(event);
