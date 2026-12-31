trustedTypes.createPolicy("default", {
  createScript(input, type, sink) {
    console.log(input, type, sink);
    return `trusted ${input}`;
  },
});
const script = document.createElement("script");
script.append("plain");
document.body.append(script);
console.log(script.text);
