const frame = document.createElement("iframe");
document.body.append(frame);
const child = frame.contentWindow;
const url = URL.createObjectURL(new Blob(["parent's"]));
child.fetch(url);
child.URL.revokeObjectURL(url);
fetch(url);

const childURL = child.URL.createObjectURL(new Blob(["child's"]));
console.log(childURL.startsWith("blob:https://example.org/"));
fetch(childURL);
frame.remove();
fetch(childURL);
fetch(child.URL.createObjectURL(new Blob(["late"])));
