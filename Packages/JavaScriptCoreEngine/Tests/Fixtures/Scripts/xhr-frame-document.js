const frame = document.createElement("iframe");
document.body.appendChild(frame);
frame.contentDocument.body.textContent = "caf\u00e9";
class OwnDocument extends Document {}
for (const body of [frame.contentDocument, new OwnDocument(), Object.create(Document.prototype)]) {
  const xhr = new XMLHttpRequest();
  xhr.open("POST", "data.txt");
  xhr.send(body);
}
