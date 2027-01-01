// Tells the top window which of the requests for a URL with a marker in it this document's
// policies blocked, and the violations it heard of.
window.violations = [];
document.addEventListener("securitypolicyviolation", (event) => {
  window.violations.push(event.blockedURI);
});

async function reportPolicies(name) {
  const blocked = [];
  for (const marker of ["first", "second"]) {
    try {
      await fetch(`http://web-platform.test:8000/support/data-file.txt?${marker}`);
    } catch {
      blocked.push(marker);
    }
  }
  await new Promise((resolve) => setTimeout(resolve, 0));
  const violations = window.violations;
  top.postMessage(
    { name, blocked, violations, base: document.baseURI, origin: self.origin }, "*");
}
