# At a time when both a timer and a frame are due, the deterministic host runs the timer's task first

The standard leaves the choice between task queues to the loop, and the rendering task is queued by the in-parallel steps whenever the opportunity comes; real browsers differ.
Tests that care can call `renderFrame()` themselves.
