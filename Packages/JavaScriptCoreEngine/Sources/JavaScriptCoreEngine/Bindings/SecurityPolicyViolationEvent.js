// SecurityPolicyViolationEvent, which the document gets for each Content Security Policy
// violation a check reports: so far, Trusted Types'.
// https://w3c.github.io/webappsec-csp/#violation-events
(function (native, bindings) {
  "use strict";

  const dispositions = ["enforce", "report"];

  // https://webidl.spec.whatwg.org/#es-unsigned-short and #es-unsigned-long
  const unsignedShort = (value) => (Math.trunc(Number(value)) || 0) & 0xFFFF;
  const unsignedLong = (value) => (Math.trunc(Number(value)) || 0) >>> 0;

  class SecurityPolicyViolationEvent extends bindings.interfaces.Event {
    #members;

    constructor(type, init = {}) {
      if (arguments.length === 0) throw new TypeError("SecurityPolicyViolationEvent needs a type");
      super(type, init ?? {});
      const options = init ?? {};
      const string = (name) => (options[name] === undefined ? "" : bindings.usvString(options[name]));
      const disposition = options.disposition === undefined ? "enforce" : String(options.disposition);
      if (!dispositions.includes(disposition)) {
        throw new TypeError(`${disposition} is not a SecurityPolicyViolationEventDisposition`);
      }
      this.#members = {
        documentURI: string("documentURI"),
        referrer: string("referrer"),
        blockedURI: string("blockedURI"),
        effectiveDirective: options.effectiveDirective === undefined ? "" : String(options.effectiveDirective),
        violatedDirective: options.violatedDirective === undefined ? "" : String(options.violatedDirective),
        originalPolicy: options.originalPolicy === undefined ? "" : String(options.originalPolicy),
        sourceFile: string("sourceFile"),
        sample: options.sample === undefined ? "" : String(options.sample),
        disposition,
        statusCode: unsignedShort(options.statusCode ?? 0),
        lineNumber: unsignedLong(options.lineNumber ?? 0),
        columnNumber: unsignedLong(options.columnNumber ?? 0),
      };
    }

    get documentURI() { return this.#members.documentURI; }
    get referrer() { return this.#members.referrer; }
    get blockedURI() { return this.#members.blockedURI; }
    get effectiveDirective() { return this.#members.effectiveDirective; }
    get violatedDirective() { return this.#members.violatedDirective; }
    get originalPolicy() { return this.#members.originalPolicy; }
    get sourceFile() { return this.#members.sourceFile; }
    get sample() { return this.#members.sample; }
    get disposition() { return this.#members.disposition; }
    get statusCode() { return this.#members.statusCode; }
    get lineNumber() { return this.#members.lineNumber; }
    get columnNumber() { return this.#members.columnNumber; }
  }
  Object.defineProperty(SecurityPolicyViolationEvent.prototype, Symbol.toStringTag, {
    value: "SecurityPolicyViolationEvent", configurable: true,
  });

  // Fires a `securitypolicyviolation` event at the document for each of a check's
  // violations, in a task, as "report a violation" does for a violation whose global is a
  // window. A realm with no timers fires them at once.
  // https://w3c.github.io/webappsec-csp/#report-violation
  bindings.reportViolations = function (violations) {
    const document = globalThis.document;
    if (document === undefined || document === null || violations.length === 0) return;
    const fire = () => fireViolations(document, violations);
    if (bindings.queueTask === undefined) fire();
    else bindings.queueTask(fire);
  };

  // Fires the events at once, for a caller already in a task of its own: at the violations'
  // element, given by its handle, unless it has none or it is no longer in the document.
  bindings.fireViolations = function (violations, handle) {
    const document = globalThis.document;
    if (document === undefined || document === null) return;
    const element = handle === undefined ? null : bindings.wrap(handle);
    const isInDocument = element !== null && element.isConnected && element.ownerDocument === document;
    fireViolations(document, violations, isInDocument ? element : document);
  };

  function fireViolations(document, violations, target = document) {
    for (const violation of violations) {
      const event = new SecurityPolicyViolationEvent("securitypolicyviolation", {
        bubbles: true,
        composed: true,
        documentURI: document.URL,
        blockedURI: violation.blockedURI,
        effectiveDirective: violation.effectiveDirective,
        violatedDirective: violation.effectiveDirective,
        originalPolicy: violation.originalPolicy,
        sample: violation.sample,
        disposition: violation.disposition,
        statusCode: 200,
      });
      target.dispatchEvent(bindings.trusted(event));
    }
  };

  bindings.expose("SecurityPolicyViolationEvent", SecurityPolicyViolationEvent);
})
