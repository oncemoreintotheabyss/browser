for (const sandbox of [null, "allow-scripts", "allow-scripts ALLOW-SAME-ORIGIN", ""]) {
  const frame = document.createElement("iframe");
  if (sandbox !== null) frame.setAttribute("sandbox", sandbox);
  frame.src = "child.html";
  document.body.appendChild(frame);
}
