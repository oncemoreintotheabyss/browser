const url = new Request("data.txt").url;
console.log("before", performance.getEntriesByName(url).length);
fetch("data.txt").then(() => {
  const entries = performance.getEntriesByName(url);
  const entry = entries[0];
  console.log(
    "after",
    entries.length,
    entry.name === url,
    entry.entryType,
    entry.initiatorType,
    entry instanceof PerformanceResourceTiming,
    entry instanceof PerformanceEntry,
    entry.responseEnd >= entry.startTime,
    performance.getEntriesByType("resource").length,
    performance.getEntries().length,
    performance.getEntriesByName(url, "mark").length
  );
});
