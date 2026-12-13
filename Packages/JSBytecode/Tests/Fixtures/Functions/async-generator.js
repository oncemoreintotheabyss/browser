async function* pairs(a) { const x = await a; const y = yield x; return y; }
const object = { async *method() { yield; return; } };
