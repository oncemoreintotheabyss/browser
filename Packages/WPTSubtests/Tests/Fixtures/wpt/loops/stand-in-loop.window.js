// Waits for the stand-in DOM to change, which it never does, as
// css/selectors/invalidation/first-child-last-child.html does.
test(() => {}, "before the loop");
const target = document.getElementById("target");
const first = document.createElement("div");
while (target.firstElementChild !== first) {
  target.firstElementChild.remove();
}
test(() => {}, "after the loop");
