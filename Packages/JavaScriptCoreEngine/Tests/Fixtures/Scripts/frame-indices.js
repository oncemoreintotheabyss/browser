const first = document.createElement("iframe");
const second = document.createElement("iframe");
console.log(window[0]);
document.body.append(first, second);
console.log(window[0] === first.contentWindow, frames[1] === second.contentWindow, self[2],
  Object.keys(window).includes("1"));
first.remove();
console.log(window[0] === second.contentWindow, window[1]);
