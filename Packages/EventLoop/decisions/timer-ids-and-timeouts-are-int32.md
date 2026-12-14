# Timer IDs and timeouts are `Int32`

They are Web IDL `long`s; converting the JavaScript argument (ToInt32 wraps 2^32 to 0) is the bindings' job.
