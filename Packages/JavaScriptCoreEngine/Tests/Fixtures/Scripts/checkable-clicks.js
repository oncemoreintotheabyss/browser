"use strict";

const byId = (id) => document.getElementById(id);
const log = [];
for (const id of ["newsletter", "basic", "premium"]) {
  const element = byId(id);
  for (const type of ["input", "change"]) {
    element.addEventListener(type, (event) =>
      log.push(`${id}:${event.type}:${event.bubbles}:${event.isTrusted}:${element.checked}`));
  }
}

const newsletter = byId("newsletter");
newsletter.indeterminate = true;
let checkedDuringClick = null;
newsletter.addEventListener("click", () => { checkedDuringClick = newsletter.checked; }, { once: true });
newsletter.click();
console.log(newsletter.checked, checkedDuringClick, newsletter.indeterminate, log.join(" "));

log.length = 0;
newsletter.indeterminate = true;
newsletter.addEventListener("click", (event) => event.preventDefault(), { once: true });
newsletter.click();
console.log(newsletter.checked, newsletter.indeterminate, log.length);

const basic = byId("basic");
const premium = byId("premium");
basic.click();
console.log(basic.checked, premium.checked, log.join(" "));

log.length = 0;
basic.click();
console.log(basic.checked, log.length);

premium.addEventListener("click", (event) => event.preventDefault(), { once: true });
premium.click();
console.log(basic.checked, premium.checked, log.length);

const detached = document.createElement("input");
detached.type = "checkbox";
let changes = 0;
detached.addEventListener("change", () => { changes += 1; });
detached.click();
console.log(detached.checked, changes);
