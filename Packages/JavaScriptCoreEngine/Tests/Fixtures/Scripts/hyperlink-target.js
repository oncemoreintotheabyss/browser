const frame = document.createElement("iframe");
frame.setAttribute("name", "Named");
document.body.appendChild(frame);

const link = (href, target) => {
  const anchor = document.createElement("a");
  anchor.setAttribute("href", href);
  anchor.setAttribute("target", target);
  document.body.appendChild(anchor);
  return anchor;
};
link("named.html", "Named").click();
link("other-case.html", "named").click();
link("blank.html", "_BLANK").click();
link("top.html", "_top").click();
