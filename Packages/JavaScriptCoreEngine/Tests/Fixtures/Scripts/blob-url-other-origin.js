window.blobURL = URL.createObjectURL(new Blob(["parent's"]));
const frame = document.createElement("iframe");
frame.src = "child.html";
document.body.append(frame);
