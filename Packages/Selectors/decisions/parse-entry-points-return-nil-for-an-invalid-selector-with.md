# Parse entry points return `nil` for an invalid selector, with no reason

The specification's parse hooks return a selector or failure, and that is all Style needs to drop a rule.
Add an error type when developer tools want to say why.
