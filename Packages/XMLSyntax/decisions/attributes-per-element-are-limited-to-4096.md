# Attributes per element are limited to 4096

A start tag with more than 4096 attributes is a fatal error.
Neither libxml2 nor expat limits the count; the limit is ours, to bound the memory and the duplicate-attribute check of one start tag on hostile input.
Duplicate attributes are found with a hash set, so the check is linear, and no real document comes near 4096 attributes on one element.
