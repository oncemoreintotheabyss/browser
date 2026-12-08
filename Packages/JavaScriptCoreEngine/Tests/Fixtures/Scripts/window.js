console.log(window === globalThis, self === window, typeof window.console);
window = 1;
console.log(window === globalThis);
