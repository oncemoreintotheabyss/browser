const keepalive = (path, size) => fetch(path, { method: "POST", keepalive: true, body: "*".repeat(size) });
keepalive("/most", 65535)
  .then((response) => response.text())
  .then(() => console.log("most read"));
keepalive("/over", 2).catch((error) => console.log(`over ${error.name}`));
keepalive("/fits", 1).then(() => console.log("fits answered"));
