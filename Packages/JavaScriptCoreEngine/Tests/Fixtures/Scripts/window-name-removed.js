const old = frame.contentWindow;
console.log(old.name);
frame.remove();
old.name = "gone";
console.log(`[${old.name}]`);
