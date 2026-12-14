# A timer's wait counts only fully active time

Each document keeps its total fully active time, and a timeout is due when that total reaches start plus timeout, as step 4.1 says ("not necessarily consecutively").
While a document is not fully active its timers have no deadline.
