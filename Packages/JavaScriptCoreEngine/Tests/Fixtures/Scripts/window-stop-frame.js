const frame = document.createElement("iframe");
document.body.appendChild(frame);
frame.contentWindow.fetch("https://example.org/frame.txt").then(undefined, (error) => console.log("frame", error.name));
stop();
