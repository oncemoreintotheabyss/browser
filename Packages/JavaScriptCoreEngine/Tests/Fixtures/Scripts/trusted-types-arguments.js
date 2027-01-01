const outcome = (body) => {
  try { return String(body()); } catch (error) { return error.name; }
};
const policy = trustedTypes.createPolicy("policy", {
  createHTML: (input) => input,
  createScript: (input) => input,
  createScriptURL: (input) => input,
});

console.log(outcome(() => policy.createHTML()), outcome(() => policy.createScript()), outcome(() => policy.createScriptURL()));
console.log(outcome(() => trustedTypes.isHTML()), outcome(() => trustedTypes.isScript()), outcome(() => trustedTypes.isScriptURL()));

const { isHTML, isScript, isScriptURL, getAttributeType, getPropertyType } = trustedTypes;
console.log(outcome(() => isHTML("a")), outcome(() => isScript("a")), outcome(() => isScriptURL("a")));
console.log(outcome(() => getAttributeType("script", "src")), outcome(() => getPropertyType("script", "src")));

const getter = Object.getOwnPropertyDescriptor(window, "trustedTypes").get;
console.log(outcome(() => getter.call({})), outcome(() => getter.call(undefined)), getter.name);
console.log(trustedTypes.createPolicy.length);
