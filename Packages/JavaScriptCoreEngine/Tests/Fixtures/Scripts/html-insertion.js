const errorName = (body) => {
  try {
    body();
    return "none";
  } catch (error) {
    return error.name;
  }
};

const division = document.createElement("div");
division.innerHTML = "<span>m</span>";
const middle = division.firstChild;
division.appendHTML("<i onclick=x>a</i><script>1</script>");
division.prependHTML("<b>p</b>");
middle.beforeHTML("<s>b</s>");
middle.afterHTML("<u>f</u>");
console.log(division.innerHTML);

middle.replaceWithHTML("<em>r</em>");
console.log(division.innerHTML);

const text = division.lastChild.appendChild(document.createTextNode("t"));
text.afterHTML("<q>x</q>");
text.replaceWithHTMLUnsafe("<script>2</script>");
console.log(division.lastChild.innerHTML);

division.appendHTMLUnsafe("<i onclick=y>c</i>");
division.prependHTMLUnsafe("<s>d</s>", { sanitizer: { removeElements: ["s"] } });
division.firstChild.beforeHTMLUnsafe("<a>e</a>");
division.firstChild.afterHTMLUnsafe("<a>g</a>");
console.log(division.innerHTML);

const row = document.createElement("table").appendChild(document.createElement("tr"));
row.appendHTML("<td>1</td>");
console.log(row.innerHTML);

const template = document.createElement("template");
template.appendHTML("<b>1</b>");
template.content.firstChild.afterHTML("<i>2</i>");
console.log(template.childNodes.length, template.content.childNodes.length);

const orphan = document.createElement("p");
orphan.beforeHTML("<b>1</b>");
orphan.afterHTMLUnsafe("<b>1</b>");
orphan.replaceWithHTML("<b>1</b>");
console.log(orphan.parentNode);

const html = document.documentElement;
console.log(
  errorName(() => html.appendHTML("x")),
  errorName(() => document.body.beforeHTML("x")),
  errorName(() => template.appendChild(document.createElement("p")).afterHTML("x")),
  errorName(() => document.createDocumentFragment().appendChild(document.createElement("p")).beforeHTML("x")),
  errorName(() => division.appendHTML()),
);
