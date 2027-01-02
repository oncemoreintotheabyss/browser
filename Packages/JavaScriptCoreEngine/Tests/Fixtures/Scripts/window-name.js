const frame = document.createElement("iframe");
frame.name = "first";
document.body.append(frame);
const child = frame.contentWindow;
console.log(`[${name}] ${child.name} ${"name" in window}`);

name = 5;
frame.name = "attribute";
console.log(`${name} ${typeof name} ${child.name}`);
child.name = "script";
frame.src = "child.html";

window.frame = frame;
