document.addEventListener("securitypolicyviolation", (event) => {
  console.log("violation", event.effectiveDirective, event.sample);
});
const parsed = document.getElementById("parsed");
parsed.dispatchEvent(new Event("click"));
console.log(parsed.onclick);

const later = document.getElementById("later");
later.setAttribute("onclick", "console.log('allowed ran')");
later.dispatchEvent(new Event("click"));
later.setAttribute("onclick", "console.log('blocked ran')");
later.dispatchEvent(new Event("click"));
