const violations = [];
document.addEventListener("securitypolicyviolation", (event) => {
  violations.push(`${event.effectiveDirective} ${event.blockedURI} ${event.sample} ${event.disposition}`);
});
const outcome = (body) => {
  try { body(); return "allowed"; } catch (error) { return error.name; }
};

console.log(outcome(() => trustedTypes.createPolicy("other", {})), violations.pop());
const policy = trustedTypes.createPolicy("allowed", {
  createHTML: (input) => input,
  createScript: (input) => input,
  createScriptURL: (input) => input,
});

const div = document.createElement("div");
console.log(outcome(() => { div.innerHTML = "<b>plain</b>"; }), div.innerHTML, violations.pop());
div.innerHTML = policy.createHTML("<i>trusted</i>");
console.log(div.innerHTML);
console.log(outcome(() => div.insertAdjacentHTML("beforeend", "<b>")), outcome(() => new DOMParser().parseFromString("<p>", "text/html")));

console.log(outcome(() => div.setAttribute("onclick", "go()")), div.hasAttribute("onclick"), violations.pop());
console.log(outcome(() => div.setAttribute("title", "fine")), div.title);
div.setAttribute("ONCLICK", policy.createScript("go()"));
console.log(div.getAttribute("onclick"));
console.log(outcome(() => { div.attributes.onclick.value = "again()"; }), div.getAttribute("onclick"));
console.log(outcome(() => { div.attributes.onclick.value = policy.createScript("again()"); }), div.getAttribute("onclick"));
violations.pop();
const loose =document.createAttribute("onclick");
loose.value = "loose()";
console.log(outcome(() => div.setAttributeNode(loose)), div.getAttribute("onclick"));

const script = document.createElement("script");
console.log(outcome(() => { script.src = "a.js"; }), outcome(() => { script.text = "1"; }), outcome(() => { script.textContent = "1"; }), outcome(() => { script.innerText = "1"; }));
script.src = policy.createScriptURL("b.js");
script.text = policy.createScript("2");
console.log(script.getAttribute("src"), script.textContent);
const iframe = document.createElement("iframe");
console.log(outcome(() => { iframe.srcdoc = "<p>"; }), outcome(() => iframe.setAttribute("srcdoc", "<p>")));
document.createElement("p").textContent = "not a sink";
document.createElement("p").innerText = "not a sink";
const replaced = div.appendChild(document.createElement("i"));
console.log(outcome(() => { replaced.outerHTML = "<b>x</b>"; }), replaced.parentNode === div);
console.log(outcome(() => document.createRange().createContextualFragment("<b>x</b>")));

trustedTypes.createPolicy("default", { createHTML: (input, type, sink) => `${input} via ${type} at ${sink}` });
div.innerHTML = "defaulted";
console.log(div.innerHTML);
console.log(violations.length);
