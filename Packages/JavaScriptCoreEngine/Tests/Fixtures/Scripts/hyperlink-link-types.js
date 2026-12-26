const link = (href, target, rel, policy) => {
  const anchor = document.createElement("a");
  anchor.setAttribute("href", href);
  anchor.setAttribute("target", target);
  if (rel !== null) anchor.setAttribute("rel", rel);
  if (policy !== null) anchor.setAttribute("referrerpolicy", policy);
  document.body.appendChild(anchor);
  return anchor;
};
link("blank.html", "_blank", null, null).click();
link("opener.html", "_BLANK", "opener", "no-such-policy").click();
link("noreferrer.html", "popup", "NoReferrer", "origin").click();
link("policy.html", "popup", null, "ORIGIN").click();
const frame = document.createElement("iframe");
frame.setAttribute("name", "Named");
document.body.appendChild(frame);
link("framed.html", "Named", "noreferrer", null).click();
