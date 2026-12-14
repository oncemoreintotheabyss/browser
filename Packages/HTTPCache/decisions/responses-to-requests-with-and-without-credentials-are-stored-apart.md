# Responses to requests with and without credentials are stored apart

, by Firefox's rule that the tentative web-platform-tests expect, before whatwg/fetch#1253 settles: a request without credentials (Fetch's includeCredentials, worked out here from the credentials mode and response tainting, which Fetch keeps internal) has `anonymous` in its primary key; one with them keeps the key it had, so stored entries are still found.
An unsafe request invalidates both.
Rejected: one shared entry, as the standard has it today, which lets an anonymous request be answered with a response personalised by cookies.
