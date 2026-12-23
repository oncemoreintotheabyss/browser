const video = document.createElement("video");
video.setAttribute("crossorigin", "use-credentials");
video.onload = () => console.log("video load");
video.onerror = (event) => console.log(`video error ${event.isTrusted}`);
video.setAttribute("src", "first.mp4");
video.src = "movie.mp4";

const audio = document.createElement("audio");
audio.onerror = (event) => console.log(`audio error ${event.isTrusted}`);
audio.setAttribute("src", "sound.mp3");

const anonymous = document.createElement("audio");
anonymous.crossOrigin = "";
anonymous.src = "anonymous.mp3";

console.log(
  `${video instanceof HTMLVideoElement} ${audio instanceof HTMLAudioElement} ` +
  `${audio instanceof HTMLMediaElement} ${video.src} ${video.crossOrigin} ${anonymous.crossOrigin}`);
