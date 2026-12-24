const thrown = (call) => {
  try {
    call();
    return "none";
  } catch (error) {
    return error.name;
  }
};
const ui = new UIEvent("focus", { view: window, detail: 2.7 });
console.log(ui instanceof Event, ui.view === window, ui.detail, ui.which, Object.prototype.toString.call(ui));
console.log(thrown(() => new UIEvent("focus", { view: {} })), thrown(() => new UIEvent()), new UIEvent("x").view);
const mouse = new MouseEvent("click", {
  bubbles: true, clientX: 10.5, clientY: 20, screenX: 1, button: 2, buttons: 3, ctrlKey: true,
  modifierCapsLock: true, relatedTarget: document.body
});
console.log(mouse instanceof UIEvent, mouse.bubbles, mouse.clientX, mouse.clientY, mouse.x, mouse.pageY,
  mouse.screenX, mouse.button, mouse.buttons, mouse.ctrlKey, mouse.shiftKey,
  mouse.getModifierState("Control"), mouse.getModifierState("CapsLock"), mouse.getModifierState("Nope"),
  mouse.relatedTarget === document.body);
console.log(thrown(() => new MouseEvent("click", { clientX: NaN })),
  thrown(() => new MouseEvent("click", { relatedTarget: 1 })), new MouseEvent("click").button);
const legacy = new MouseEvent("x");
legacy.initMouseEvent("click", true, true, window, 1, 2, 3, 4, 5, false, true);
console.log(legacy.type, legacy.bubbles, legacy.detail, legacy.clientY, legacy.altKey, legacy.view === window);
