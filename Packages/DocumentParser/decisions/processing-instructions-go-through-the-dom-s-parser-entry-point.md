# Processing instructions go through the DOM's parser entry point

, `createProcessingInstruction(uncheckedTarget:data:in:)`, which checks nothing.
It replaced a call to the script-facing method that could refuse the node.
