document.addEventListener("securitypolicyviolation", (event) => {
  console.log("violation", event.effectiveDirective, event.sample);
});
