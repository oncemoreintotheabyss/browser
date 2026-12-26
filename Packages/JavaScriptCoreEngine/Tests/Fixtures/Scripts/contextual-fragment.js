const range = document.createRange();
range.selectNodeContents(document.body);
const inBody = range.createContextualFragment("<td>x</td><i>y</i>");
console.log(inBody.childNodes.length, inBody.firstChild.nodeName, inBody.lastChild.nodeName);

const table = document.body.appendChild(document.createElement("table"));
table.innerHTML = "<tr><td>a</td></tr>";
const cell = document.createRange();
cell.setStart(table.querySelector("tr"), 0);
const inRow = cell.createContextualFragment("<td>b</td>");
console.log(inRow.firstChild.nodeName, table.querySelectorAll("td").length);

const atDocument = document.createRange();
console.log(atDocument.createContextualFragment("<p>z</p>").firstChild.nodeName);

document.body.appendChild(range.createContextualFragment("<script>1</script>"));
const parsed = document.createElement("div");
parsed.innerHTML = "<script>2</script>";
document.body.appendChild(parsed);
