const frameset = document.createElement("frameset");
console.log(frameset instanceof HTMLFrameSetElement, Object.prototype.toString.call(frameset));
frameset.setAttribute("onhashchange", "console.log('hash changed')");
dispatchEvent(new Event("hashchange"));
console.log(frameset.onhashchange === window.onhashchange);
