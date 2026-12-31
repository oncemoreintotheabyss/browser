const samples = [];
document.addEventListener("securitypolicyviolation", (event) => samples.push(event.sample));
const policy = trustedTypes.createPolicy("allowed", { createScript: (input) => input });
const makeScript = (text) => {
  const script = document.createElement("script");
  script.text = policy.createScript(text);
  return script;
};
const insert = (script) => {
  document.body.append(script);
  console.log(samples.pop() ?? "none");
};

const untrusted = document.createElement("script");
untrusted.append("untrusted");
insert(untrusted);

const nodeSetter = document.createElement("script");
Object.getOwnPropertyDescriptor(Node.prototype, "textContent").set.call(nodeSetter, "node setter");
insert(nodeSetter);

const changed = makeScript("trusted");
changed.append(" + more");
insert(changed);

document.body.append(makeScript("trusted"));
const split = makeScript("split");
split.firstChild.splitText(2);
insert(split);
