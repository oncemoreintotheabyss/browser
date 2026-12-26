console.log(
  innerWidth, innerHeight, outerWidth, outerHeight, scrollX, scrollY, pageXOffset, pageYOffset,
  screenX, screenY, screenLeft, screenTop, devicePixelRatio);
console.log(
  screen instanceof Screen, screen === window.screen, screen.width, screen.height,
  screen.availWidth, screen.availHeight, screen.colorDepth, screen.pixelDepth);

innerWidth = 5;
console.log(innerWidth, Object.getOwnPropertyDescriptor(window, "innerWidth").value);
console.log(origin);
