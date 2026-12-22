fetch("/again", { method: "POST", keepalive: true, body: "*".repeat(65535) })
  .catch((error) => console.log(`again ${error.name}`));
