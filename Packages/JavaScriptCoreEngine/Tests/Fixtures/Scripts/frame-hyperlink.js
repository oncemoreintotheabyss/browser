const frame = document.createElement("iframe");
document.body.appendChild(frame);
const childDocument = frame.contentDocument;

const link = childDocument.createElement("a");
link.setAttribute("href", "linked.html");
childDocument.body.appendChild(link);
link.click();

const canceled = childDocument.createElement("a");
canceled.setAttribute("href", "canceled.html");
canceled.addEventListener("click", (event) => event.preventDefault());
childDocument.body.appendChild(canceled);
canceled.click();

const area = childDocument.createElement("area");
area.setAttribute("href", "https://example.com/area.html");
const inner = childDocument.createElement("span");
area.appendChild(inner);
childDocument.body.appendChild(area);
inner.click();

const bare = childDocument.createElement("a");
childDocument.body.appendChild(bare);
bare.click();

const own = document.createElement("a");
own.setAttribute("href", "top.html");
document.body.appendChild(own);
own.click();
console.log(location.href);
