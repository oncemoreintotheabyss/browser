const input = document.getElementById("input");
console.log(input.dispatchEvent(new Event("click", { cancelable: true })));
document.getElementById("plain").dispatchEvent(new Event("click"));
