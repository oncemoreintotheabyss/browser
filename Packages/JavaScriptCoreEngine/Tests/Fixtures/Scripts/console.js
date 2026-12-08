console.log("hello", 42, true);
console.warn("careful");
console.error("broken");
console.assert(1 + 1 === 2, "never shown");
console.assert(false, "shown");
console.group("ignored names exist");
console.groupEnd();
