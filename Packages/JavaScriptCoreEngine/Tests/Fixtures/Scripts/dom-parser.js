const parsed = new DOMParser().parseFromString('<div id="x" title="t">hi</div>', "text/html");
console.log(
  parsed instanceof Document,
  parsed !== document,
  parsed.getElementById("x").title,
  parsed.querySelector("div").textContent,
  document.getElementById("x")
);
try {
  new DOMParser().parseFromString("<a/>", "application/xml");
} catch (error) {
  console.log(error.name);
}
