const frame = document.createElement("iframe");
document.body.appendChild(frame);
const child = frame.contentWindow;
child.location = "first.html";
child.location.href = "second.html";
child.location.assign("third.html");
child.location.replace("fourth.html");
let failure = "none";
try {
  child.location = "https://exa mple.org/";
} catch (error) {
  failure = `${error.name} ${error instanceof child.DOMException}`;
}
console.log(failure, child.location.href);
