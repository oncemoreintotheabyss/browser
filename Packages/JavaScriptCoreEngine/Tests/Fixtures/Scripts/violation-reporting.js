document.addEventListener("securitypolicyviolation", (event) => {
  console.log(
    event.isTrusted,
    event.effectiveDirective,
    event.violatedDirective,
    event.blockedURI,
    event.sample,
    event.originalPolicy,
    event.disposition,
  );
});
console.log("listening");
