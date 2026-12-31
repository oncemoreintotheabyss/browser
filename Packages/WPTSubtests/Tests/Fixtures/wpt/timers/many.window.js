// Sets a longer timer and a shorter one in each of thousands of timers, as a read loop with a
// deadline does, so thousands wait at once.
let count = 0;
function again() {
  count += 1;
  setTimeout(() => {}, 1_000_000 - count);
  if (count < 9_999) {
    setTimeout(again, 1);
  } else {
    test(() => {}, "after thousands of timers");
  }
}
setTimeout(again, 1);
