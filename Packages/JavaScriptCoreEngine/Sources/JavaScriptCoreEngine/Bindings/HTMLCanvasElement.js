// HTMLCanvasElement, CanvasRenderingContext2D, and ImageData, as far as drawing an `img` and
// reading the pixels back: a canvas's bitmap is held here as unpremultiplied RGBA, `drawImage()`
// draws an image's pixels, which the page decodes (DOMBindings+Canvas.swift), with source-over
// compositing and nearest-neighbor scaling, and `getImageData()` copies them out. Nothing
// else draws, and a canvas is never painted.
// https://html.spec.whatwg.org/multipage/canvas.html
(function (native, bindings) {
  "use strict";

  // `width` and `height`: the attribute as the rules for parsing non-negative integers give
  // it, or the default.
  // https://html.spec.whatwg.org/multipage/canvas.html#attr-canvas-width
  function dimension(canvas, name, fallback) {
    const match = /^[\t\n\f\r ]*\+?([0-9]+)/.exec(canvas.getAttribute(name) ?? "");
    if (match === null) return fallback;
    const value = Number(match[1]);
    return value <= 2147483647 ? value : fallback;
  }

  const contexts = new WeakMap();
  const states = new WeakMap();

  class HTMLCanvasElement extends bindings.interfaces.HTMLElement {
    constructor() { bindings.illegalConstructor(); }

    get width() { return dimension(this, "width", 300); }
    set width(value) { this.setAttribute("width", String(value >>> 0)); }
    get height() { return dimension(this, "height", 150); }
    set height(value) { this.setAttribute("height", String(value >>> 0)); }

    // Only "2d" makes a context; the same one every time.
    // https://html.spec.whatwg.org/multipage/canvas.html#dom-canvas-getcontext
    getContext(contextId) {
      if (arguments.length < 1) throw new TypeError("getContext needs 1 argument");
      if (String(contextId) !== "2d") return null;
      let context = contexts.get(this);
      if (context === undefined) {
        context = Object.create(CanvasRenderingContext2D.prototype);
        states.set(context, { canvas: this, width: 0, height: 0, data: null, originClean: true });
        contexts.set(this, context);
      }
      return context;
    }
  }
  bindings.expose("HTMLCanvasElement", HTMLCanvasElement);

  // The context's bitmap, as big as its canvas, transparent black again whenever the canvas's
  // size has changed.
  // https://html.spec.whatwg.org/multipage/canvas.html#concept-canvas-set-bitmap-dimensions
  function bitmap(context) {
    const state = states.get(context);
    if (state === undefined) throw new TypeError("Illegal invocation");
    const width = state.canvas.width;
    const height = state.canvas.height;
    if (state.data === null || state.width !== width || state.height !== height) {
      state.width = width;
      state.height = height;
      state.data = new Uint8ClampedArray(width * height * 4);
    }
    return state;
  }

  // The pixels of the image `drawImage()` was given, or null to draw nothing; throws for a
  // broken image. Only an `img` is drawn.
  // https://html.spec.whatwg.org/multipage/canvas.html#check-the-usability-of-the-image-argument
  function sourcePixels(image) {
    if (!(image instanceof bindings.interfaces.HTMLImageElement)) {
      throw new TypeError("drawImage draws an HTMLImageElement");
    }
    const loaded = bindings.imageForCanvas(image);
    if (loaded === "broken") {
      throw bindings.makeDOMException("InvalidStateError", "The image is broken");
    }
    if (loaded === null) return null;
    const answer = native.imagePixels(loaded);
    if (answer.length === 0) return null;
    const bytes = answer[2];
    const data = new Uint8ClampedArray(bytes.length);
    for (let index = 0; index < bytes.length; index++) data[index] = bytes.charCodeAt(index);
    return { width: Number(answer[0]), height: Number(answer[1]), data, originClean: answer[3] === "true" };
  }

  // Source-over, for unpremultiplied colors: the source pixel at `from` in `source` over the
  // destination pixel at `to` in `destination`.
  // https://drafts.fxtf.org/compositing/#porterduffcompositingoperators_srcover
  function composite(source, from, destination, to) {
    const sourceAlpha = source[from + 3] / 255;
    const destinationAlpha = destination[to + 3] / 255;
    const alpha = sourceAlpha + destinationAlpha * (1 - sourceAlpha);
    for (let channel = 0; channel < 3; channel++) {
      const color = alpha === 0 ? 0 :
        (source[from + channel] * sourceAlpha +
          destination[to + channel] * destinationAlpha * (1 - sourceAlpha)) / alpha;
      destination[to + channel] = Math.round(color);
    }
    destination[to + 3] = Math.round(alpha * 255);
  }

  // `drawImage(image, dx, dy)`, `drawImage(image, dx, dy, dw, dh)`, and
  // `drawImage(image, sx, sy, sw, sh, dx, dy, dw, dh)`, in whole pixels.
  // https://html.spec.whatwg.org/multipage/canvas.html#dom-context-2d-drawimage
  function drawImage(context, image, numbers) {
    const pixels = sourcePixels(image);
    if (pixels === null) return;
    let [sx, sy, sw, sh] = [0, 0, pixels.width, pixels.height];
    let [dx, dy, dw, dh] = [numbers[0], numbers[1], pixels.width, pixels.height];
    if (numbers.length === 4) [dw, dh] = [numbers[2], numbers[3]];
    if (numbers.length === 8) {
      [sx, sy, sw, sh, dx, dy, dw, dh] = numbers;
    }
    if (!numbers.every(Number.isFinite) || sw === 0 || sh === 0 || dw === 0 || dh === 0) return;
    const state = bitmap(context);
    if (!pixels.originClean) state.originClean = false;
    for (let row = 0; row < Math.abs(dh); row++) {
      const y = Math.floor(dy) + (dh < 0 ? -row - 1 : row);
      if (y < 0 || y >= state.height) continue;
      const sourceRow = Math.floor(sy + (row + 0.5) * Math.abs(sh / dh));
      if (sourceRow < 0 || sourceRow >= pixels.height) continue;
      for (let column = 0; column < Math.abs(dw); column++) {
        const x = Math.floor(dx) + (dw < 0 ? -column - 1 : column);
        if (x < 0 || x >= state.width) continue;
        const sourceColumn = Math.floor(sx + (column + 0.5) * Math.abs(sw / dw));
        if (sourceColumn < 0 || sourceColumn >= pixels.width) continue;
        composite(
          pixels.data, (sourceRow * pixels.width + sourceColumn) * 4,
          state.data, (y * state.width + x) * 4);
      }
    }
  }

  class CanvasRenderingContext2D {
    constructor() { bindings.illegalConstructor(); }

    get canvas() { return bitmap(this).canvas; }

    drawImage(image, ...rest) {
      if (![2, 4, 8].includes(rest.length)) {
        throw new TypeError("drawImage takes 3, 5, or 9 arguments");
      }
      drawImage(this, image, rest.map(Number));
    }

    // https://html.spec.whatwg.org/multipage/canvas.html#dom-context-2d-getimagedata
    getImageData(sx, sy, sw, sh) {
      if (arguments.length < 4) throw new TypeError("getImageData needs 4 arguments");
      // Web IDL's `long`, which ToInt32 is.
      [sx, sy, sw, sh] = [sx, sy, sw, sh].map((value) => Number(value) | 0);
      if (sw === 0 || sh === 0) {
        throw bindings.makeDOMException("IndexSizeError", "The width and height must not be 0");
      }
      const state = bitmap(this);
      if (!state.originClean) {
        throw bindings.makeDOMException("SecurityError", "The canvas is not origin-clean");
      }
      if (sw < 0) [sx, sw] = [sx + sw, -sw];
      if (sh < 0) [sy, sh] = [sy + sh, -sh];
      const imageData = new ImageData(sw, sh);
      const data = imageData.data;
      for (let row = 0; row < sh; row++) {
        const y = sy + row;
        if (y < 0 || y >= state.height) continue;
        for (let column = 0; column < sw; column++) {
          const x = sx + column;
          if (x < 0 || x >= state.width) continue;
          const from = (y * state.width + x) * 4;
          data.set(state.data.subarray(from, from + 4), (row * sw + column) * 4);
        }
      }
      return imageData;
    }
  }
  bindings.expose("CanvasRenderingContext2D", CanvasRenderingContext2D);

  const imageDataFields = new WeakMap();

  // https://html.spec.whatwg.org/multipage/canvas.html#imagedata
  class ImageData {
    constructor(first, second, third) {
      if (arguments.length < 2) throw new TypeError("ImageData needs 2 arguments");
      let width;
      let height;
      let data;
      if (first instanceof Uint8ClampedArray) {
        width = second >>> 0;
        if (first.length === 0 || first.length % 4 !== 0 || width === 0 ||
            (first.length / 4) % width !== 0) {
          throw bindings.makeDOMException("IndexSizeError", "The data does not fit the width");
        }
        height = third === undefined ? first.length / 4 / width : third >>> 0;
        if (height * width * 4 !== first.length) {
          throw bindings.makeDOMException("IndexSizeError", "The data does not fit the height");
        }
        data = first;
      } else {
        width = first >>> 0;
        height = second >>> 0;
        if (width === 0 || height === 0) {
          throw bindings.makeDOMException("IndexSizeError", "The width and height must not be 0");
        }
        data = new Uint8ClampedArray(width * height * 4);
      }
      imageDataFields.set(this, { width, height, data });
    }

    get width() { return fields(this).width; }
    get height() { return fields(this).height; }
    get data() { return fields(this).data; }
    get colorSpace() { fields(this); return "srgb"; }
  }

  function fields(imageData) {
    const found = imageDataFields.get(imageData);
    if (found === undefined) throw new TypeError("Illegal invocation");
    return found;
  }
  bindings.expose("ImageData", ImageData);
})
