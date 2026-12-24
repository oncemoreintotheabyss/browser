const describe = (call) => {
  try {
    call();
    return "none";
  } catch (error) {
    return `${error.name} ${error.quota} ${error.requested}`;
  }
};
// "https://example.org/one" is 23 code units, and a string body adds the 36 of
// "content-type: text/plain;charset=UTF-8": this leaves 12 of the origin's 64 KiB.
const first = new AbortController();
fetchLater("/one", { method: "POST", body: "x".repeat(65536 - 23 - 36 - 12), signal: first.signal });
console.log(
  describe(() => fetchLater("/one", { method: "POST", body: "x".repeat(13) })),
  describe(() => fetchLater("/one")),
  describe(() => fetchLater("https://example.com/other", { method: "POST", body: "x".repeat(1000) }))
);
first.abort();
console.log(describe(() => fetchLater("/one", { method: "POST", body: "x".repeat(1000) })));
