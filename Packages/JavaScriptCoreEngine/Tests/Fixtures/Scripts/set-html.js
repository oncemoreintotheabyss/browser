const errorName = (body) => {
  try {
    body();
    return "none";
  } catch (error) {
    return error.name;
  }
};

const division = document.createElement("div");
division.setHTML("a<b>b</b>c<script>d</script>e<i onclick=x>f</i>", {
  sanitizer: { replaceWithChildrenElements: ["b"] },
});
console.log(division.innerHTML, division.childNodes.length);

division.setHTML("<p onclick=x>1<script>2</script></p>");
console.log(division.innerHTML);

division.setHTML("<i>1</i><s>2</s>", { sanitizer: new Sanitizer({ removeElements: ["i"] }) });
console.log(division.innerHTML);

division.setHTMLUnsafe("<script>1</script><i onclick=x>2</i>");
console.log(division.innerHTML);

division.setHTMLUnsafe("<p>1</p><s>2</s>", { sanitizer: { removeElements: ["s"] } });
console.log(division.innerHTML);

const template = document.createElement("template");
template.setHTML("<b>1</b>");
console.log(template.childNodes.length, template.content.childNodes.length);

const script = document.createElement("script");
script.setHTML("<b>1</b>");
console.log(script.childNodes.length);

const parsed = Document.parseHTML("<p onclick=x>1<script>2</script>");
console.log(parsed.body.innerHTML, parsed instanceof Document);
console.log(Document.parseHTMLUnsafe("<p onclick=x>1").body.innerHTML);

console.log(
  errorName(() => division.setHTML("x", { sanitizer: { elements: [], removeElements: [] } })),
  errorName(() => division.setHTML("x", { sanitizer: "other" })),
  errorName(() => division.setHTML()),
  errorName(() => Document.parseHTML("x", 1)),
);
