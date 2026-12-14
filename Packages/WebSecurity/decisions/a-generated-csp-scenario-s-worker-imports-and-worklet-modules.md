# A generated CSP scenario's worker imports and worklet modules are checked by the document's list

(issue 1044), with the worker's or worklet's destination: HTML fetches a module worker's and a worklet's descendants with the outside settings object as the fetch client.
An `-import` kind first fetches its same-origin importing module, an `-import-data` kind its `data:` module, and a blocked first fetch ends the scenario.
The `securitypolicyviolation` event count is the violations the checks return.
Rejected: checking imports under the worker's own (empty) list, which the upstream expectations contradict.
