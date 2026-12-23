const loaded = document.querySelector("iframe");
console.log(frameLoads.join(","), childSawParent, loaded.contentWindow === blankWindow,
  blankWindow.parent === window, loaded.contentWindow.parent === window, window.length);
