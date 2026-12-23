window.marker = "child";
parent.childSaw = [
  window === parent[0],
  self === parent.frames[0],
  parent.document.querySelector("iframe").contentWindow === window,
].join(" ");
parent.postMessage("hello", "*");
