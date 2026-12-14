# The address field's focus ring is drawn by AddressFocusRing, not the system (issue 1508)

On macOS the address field is a plain `TextField` inside the capsule's glass, and a plain field draws no focus ring.
`AddressFocusRing` is a capsule stroked in the accent color behind the field, shown while the field has the focus and the window is key.
Rejected: `.roundedBorder`, which brings the ring back only with the gray field background the redesign dropped (#1373, judgment call 6).
