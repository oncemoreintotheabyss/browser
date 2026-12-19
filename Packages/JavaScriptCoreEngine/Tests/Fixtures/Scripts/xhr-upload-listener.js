// An asynchronous request with a body whose upload object has a listener asks for a CORS
// preflight. Without a listener, without a body, or synchronous, it does not.
function send({ listener, body, synchronous }) {
  const xhr = new XMLHttpRequest();
  if (listener) xhr.upload.addEventListener("progress", () => {});
  xhr.open("POST", "https://other.example/upload", !synchronous);
  try {
    xhr.send(body);
  } catch {
    // The test's fetcher gives a synchronous request no answer: a network error.
  }
}

send({ listener: true, body: "hi", synchronous: false });
send({ listener: false, body: "hi", synchronous: false });
send({ listener: true, body: null, synchronous: false });
send({ listener: true, body: "hi", synchronous: true });
