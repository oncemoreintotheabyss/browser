const states = [];
for (const url of ["https://other.example/stream", "/stream"]) {
  const source = new EventSource(url);
  source.onerror = () => {
    if (states.length < 2) states.push(`${url} ${source.readyState}`);
    if (states.length === 2) {
      console.log(states.join(", "));
      states.push("logged");
    }
  };
}
