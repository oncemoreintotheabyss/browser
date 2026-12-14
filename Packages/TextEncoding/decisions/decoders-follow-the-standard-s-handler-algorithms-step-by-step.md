# Decoders follow the standard's handler algorithms step by step

, one byte in, `finished`/scalars/`error`/`continue` out, with a restore queue for the bytes the standard pushes back.
Rejected: hand-optimized bulk decoders; correct before fast, and the step-by-step shape is reviewable against the standard.
