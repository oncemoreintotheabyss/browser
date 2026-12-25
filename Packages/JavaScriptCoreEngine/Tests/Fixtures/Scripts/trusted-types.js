const policy = trustedTypes.createPolicy("upper", {
  createHTML: (input, ...rest) => input.toUpperCase() + rest.join(""),
  createScript: () => null,
});
const html = policy.createHTML("<b>", 1, 2);
console.log(policy.name, html instanceof TrustedHTML, trustedTypes.isHTML(html), `${html}`, JSON.stringify(html));
const script = policy.createScript("x");
console.log(trustedTypes.isScript(script), JSON.stringify(String(script)), trustedTypes.isHTML("<b>"));
try { policy.createScriptURL("a.js"); } catch (error) { console.log(error.name); }
try { new TrustedHTML(); } catch (error) { console.log(error.name); }

console.log(trustedTypes.defaultPolicy, trustedTypes.emptyHTML === trustedTypes.emptyHTML, `[${trustedTypes.emptyScript}]`);
const fallback = trustedTypes.createPolicy("default", {});
console.log(trustedTypes.defaultPolicy === fallback);
try { trustedTypes.createPolicy("default", {}); } catch (error) { console.log(error.name); }
try { trustedTypes.createPolicy("bad", { createHTML: 1 }); } catch (error) { console.log(error.name); }

console.log(
  trustedTypes.getAttributeType("SCRIPT", "Src"), trustedTypes.getAttributeType("unknown", "onclick"),
  trustedTypes.getAttributeType("iframe", "srcdoc", "", "urn:other"),
  trustedTypes.getAttributeType("script", "href", "http://www.w3.org/2000/svg", "http://www.w3.org/1999/xlink"),
  trustedTypes.getAttributeType("ſcript", "src"));
console.log(
  trustedTypes.getPropertyType("div", "innerHTML"), trustedTypes.getPropertyType("script", "textContent"),
  trustedTypes.getPropertyType("iframe", "srcDoc"), trustedTypes.getPropertyType("img", "onerror"),
  trustedTypes.getPropertyType("script", "src", "http://www.w3.org/2000/svg"));

console.log(`${TrustedScript.fromLiteral`alert(1)`}`);
try { TrustedHTML.fromLiteral(["<b>"]); } catch (error) { console.log(error.name); }
console.log(Object.prototype.toString.call(trustedTypes), Object.prototype.toString.call(policy));
