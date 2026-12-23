const image = document.createElement("img");
image.setAttribute("referrerpolicy", "no-referrer");
image.setAttribute("crossorigin", "use-credentials");
image.onload = (event) => console.log(`load ${event.isTrusted}`);
image.onerror = (event) => console.log(`error ${event.isTrusted}`);
image.setAttribute("src", "first.png");
image.src = "a.png";

const picture = document.createElement("picture");
const source = document.createElement("source");
const pictured = document.createElement("img");
picture.append(source, pictured);
pictured.setAttribute("src", "fallback.png");
source.setAttribute("srcset", " b.png 2x, c.png");
pictured.onerror = () => console.log("picture error");

const listed = document.createElement("img");
listed.setAttribute("crossorigin", "");
listed.setAttribute("srcset", "d.png,, e.png 1x");

console.log(`${image instanceof HTMLImageElement} ${image.src} ${image.crossOrigin}`);
