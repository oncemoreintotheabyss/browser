const later = fetchLater("/later", { method: "POST", body: "hi", activateAfter: 10 });
const never = fetchLater("/never", { activateAfter: 10 });
const aborting = new AbortController();
const aborted = fetchLater("/aborted", { activateAfter: 10, signal: aborting.signal });
aborting.abort();
window.report = () => console.log(later.activated, never.activated, aborted.activated);
