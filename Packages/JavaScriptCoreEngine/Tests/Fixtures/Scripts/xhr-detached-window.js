const frame = document.createElement("iframe");
document.body.appendChild(frame);
const { DOMException: FrameException, XMLHttpRequest: FrameRequest } = frame.contentWindow;
const xhr = new FrameRequest();
xhr.open("GET", "data.txt");
frame.remove();
try {
  xhr.open("GET", "data.txt");
} catch (error) {
  console.log(error.name, error instanceof FrameException);
}
