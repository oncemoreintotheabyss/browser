// The end of the form submission algorithm, after the entry list: the action, method, and
// encoding of the submitter or the form make a URL and what it posts, and a task navigates
// the window the target chooses. A `mailto` action and the `dialog` method do nothing.
// https://html.spec.whatwg.org/multipage/form-control-infrastructure.html#form-submission-algorithm
(function (native, bindings) {
  "use strict";

  const urlEncoded = "application/x-www-form-urlencoded";
  const encodingTypes = [urlEncoded, "multipart/form-data", "text/plain"];

  // The attribute `name` of the form, or `form<name>` of the submit button that has one.
  // https://html.spec.whatwg.org/multipage/form-control-infrastructure.html#form-submission-attributes
  const attributeOf = (form, submitter, name) =>
    (submitter === form ? null : native.getAttribute(submitter, `form${name}`)) ??
      native.getAttribute(form, name) ?? "";

  // An enumerated attribute's keyword, or the first for a missing or invalid value.
  function keyword(value, keywords) {
    const lowercase = value.replace(/[A-Z]/g, (letter) => letter.toLowerCase());
    return keywords.includes(lowercase) ? lowercase : keywords[0];
  }

  // The action's URL with its query replaced, kept when it is empty.
  const withQuery = (url, query) => native.setURLAttribute(url, "search", `?${query}`)[1];

  // The URL to navigate to and what to post there, or null when submitting does nothing.
  // https://html.spec.whatwg.org/multipage/form-control-infrastructure.html#submit-mutate-action
  function submission(form, submitter, entries) {
    const method = keyword(attributeOf(form, submitter, "method"), ["get", "post", "dialog"]);
    if (method === "dialog") return null;
    const action = attributeOf(form, submitter, "action") || native.nodeURL(native.nodeDocument(form));
    const [url] = native.parseURL(action, native.nodeBaseURL(form));
    if (url === undefined) return null;
    const scheme = url.slice(0, url.indexOf(":"));
    if (scheme === "mailto") return null;
    if (scheme === "ftp" || scheme === "javascript") return { url, post: null };
    if (method === "get") return { url: withQuery(url, bindings.encodeSubmission(entries, urlEncoded).body), post: null };
    if (scheme === "data") return { url, post: null };
    const encodingType = keyword(attributeOf(form, submitter, "enctype"), encodingTypes);
    return { url, post: bindings.encodeSubmission(entries, encodingType) };
  }

  // Each form's planned navigation, which a later submission replaces.
  // https://html.spec.whatwg.org/multipage/form-control-infrastructure.html#planned-navigation
  const planned = new Map();

  bindings.navigateForm = function (form, submitter, entries) {
    if (!native.hasURLParsing() || !native.hasFormEncoding()) return;
    const made = submission(form, submitter, entries);
    if (made === null) return;
    const element = bindings.wrap(form);
    const target = attributeOf(form, submitter, "target");
    const referrerPolicy = bindings.linkTypes(element).includes("noreferrer") ? "no-referrer" : "";
    const navigate = () => {
      if (planned.get(form) !== navigate) return;
      planned.delete(form);
      bindings.navigateTarget(element, target, made.url, referrerPolicy, made.post);
    };
    planned.set(form, navigate);
    if (bindings.queueTask === undefined) navigate();
    else bindings.queueTask(navigate);
  };
})
