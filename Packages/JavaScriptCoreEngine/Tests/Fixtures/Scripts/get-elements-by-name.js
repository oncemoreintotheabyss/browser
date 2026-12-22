document.body.innerHTML = `
  <iframe name="frame" id="first"></iframe>
  <input name="frame" id="second">
  <input name="other" id="third">
  <svg><g name="frame" id="not-html"></g></svg>`;
const found = document.getElementsByName("frame");
console.log(found instanceof NodeList,[...found].map((element) => element.id).join(" "));
console.log(document.getElementsByName("missing").length, document.getElementsByName("frame")[0].nextSibling.nodeName);
try {
  document.getElementsByName();
  console.log("none");
} catch (error) {
  console.log(error.name);
}
