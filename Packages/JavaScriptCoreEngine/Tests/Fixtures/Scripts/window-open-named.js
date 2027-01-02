const popup = open("first.html", "popup");
console.log(popup.name, open("", "popup") === popup, open("second.html", "popup") === popup);
console.log(open("", "other") === popup, open("") === popup, open("", "") === popup);

const frame = document.createElement("iframe");
frame.name = "inner";
document.body.append(frame);
const inner = frame.contentWindow;
console.log(open("third.html", "inner") === inner, open("", "_self") === window, open("", "_PARENT") === window);
console.log(
  inner.open("", "popup") === popup, inner.open("", "inner") === inner, inner.open("", "_parent") === window,
  inner.open("", "_top") === window, popup.open("", "inner") === inner
);

name = "page";
console.log(popup.open("", "page") === window);

popup.close();
console.log(popup.name === "", open("", "popup") === popup);
