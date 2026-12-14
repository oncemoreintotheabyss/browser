# An exception is reported after the checkpoint that follows the callback

That is Web IDL's order for "invoke" with "report": clean up after running script (the checkpoint), then report.
Reporting may run script (an `error` listener), so it is wrapped in its own prepare and clean up.
