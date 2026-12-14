# `request_time` and `response_time` are both the moment the cache is given the response

Fetch's seam does not pass the time the request went out, so section 4.2.3's response delay is 0 and the age is the larger of the apparent age (`response_time` minus `Date`) and `Age`.
Freshening sets both to the moment of the 304.
