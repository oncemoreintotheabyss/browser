const frame = document.createElement("iframe");
frame.src = "framed.html";
document.body.append(frame);
for (const [name, target] of [["popup", open("opened.html")], ["frame", frame.contentWindow]]) {
  target.onload = ({ currentTarget }) => console.log(`${name} onload ${currentTarget.location.pathname}`);
  target.addEventListener("load", () => console.log(`${name} once`), { once: true });
  target.onerror = () => {};
  target.given = name;
}
