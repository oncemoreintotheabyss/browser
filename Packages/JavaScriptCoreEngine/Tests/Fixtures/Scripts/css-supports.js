console.log(typeof CSS, Object.prototype.toString.call(CSS), CSS.supports.length, Object.keys(CSS).join(","));
console.log(CSS.supports("color", "red"), CSS.supports("color", "invalid"), CSS.supports("unknown", "red"));
console.log(CSS.supports("(color: red)"), CSS.supports("(unknown: red)"), CSS.supports("(color: invalid)"));
let error = "none";
try { CSS.supports(); } catch (caught) { error = caught.name; }
console.log(error);
