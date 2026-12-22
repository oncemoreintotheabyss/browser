const first = performance.now();
const second = performance.now();
console.log(
  typeof first,
  first >= 0,
  second >= first,
  Math.abs(performance.timeOrigin + second - Date.now()) < 1000,
  performance === globalThis.performance,
  Object.prototype.toString.call(performance),
  JSON.stringify(performance) === JSON.stringify({ timeOrigin: performance.timeOrigin })
);
