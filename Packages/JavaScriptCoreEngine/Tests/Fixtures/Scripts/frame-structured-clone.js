const frame = document.createElement("iframe");
document.body.appendChild(frame);
const child = frame.contentWindow;
const input = document.createElement("input");
input.type = "file";

const seen = [];
child.addEventListener("message", ({ data: [blob, file, files, exception] }) => {
  seen.push(
    blob instanceof child.Blob, blob.size, blob.type,
    file instanceof child.File, file.name, file.lastModified,
    files instanceof child.FileList, files.length,
    exception instanceof child.DOMException, exception.name, exception.message);
});
child.postMessage([
  new Blob(["abc"], { type: "text/css" }),
  new File(["hi"], "a.txt", { lastModified: 5 }),
  input.files,
  new DOMException("gone", "AbortError"),
], "*");

const refused = [document.body, new AbortController(), child.document, window].map((value) => {
  try {
    child.postMessage(value, "*");
    return "cloned";
  } catch (thrown) {
    return thrown.name;
  }
});
window.report = () => console.log(`${refused.join(" ")} | ${seen.join(" ")}`);
