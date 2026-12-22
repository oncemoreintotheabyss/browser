// An author's Content-Type keeps its charset as UTF-8 for a string or URLSearchParams body,
// and as it was for any other body.
function send(contentType, body) {
  const xhr = new XMLHttpRequest();
  xhr.open("POST", "data.txt");
  xhr.setRequestHeader("Content-Type", contentType);
  xhr.send(body);
}

send("text/plain;charset=latin1", "hi");
send("text/plain;charset=utf-8", "hi");
send("text/plain;charset=latin1", new Blob(["hi"]));
send("application/xml;charset=ASCII", new URLSearchParams("a=b"));
