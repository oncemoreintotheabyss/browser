document.addEventListener("securitypolicyviolation", (event) => {
  console.log("violation", event.effectiveDirective, event.sample, event.target.id);
});
for (const sheet of document.querySelectorAll("style")) {
  sheet.onload = () => console.log("load", sheet.id);
  sheet.onerror = () => console.log("error", sheet.id);
}
console.log(document.getElementById("parsed").style.color, document.getElementById("fine").style.color);
