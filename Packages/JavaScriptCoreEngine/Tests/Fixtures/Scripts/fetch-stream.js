fetch("stream").then(async (response) => {
  console.log("answered", response.bodyUsed);
  const reader = response.body.getReader();
  for (;;) {
    const { done, value } = await reader.read();
    if (done) break;
    console.log("piece", value.join(","));
  }
  console.log("done");
});

const controller = new AbortController();
fetch("forever", { signal: controller.signal }).then((response) => {
  console.log("forever answered");
  response.body.getReader().read().catch((error) => console.log("body", error.name));
  globalThis.abortForever = () => controller.abort();
});

const early = new AbortController();
fetch("early", { signal: early.signal }).catch((error) => console.log("early", error.name));
early.abort();

fetch("head", { method: "HEAD" }).then((response) => console.log("head", response.body));
