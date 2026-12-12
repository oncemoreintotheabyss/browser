;; Three assertions count. The rest are in comments or strings, or are not
;; commands of their own.

(module
  (func (export "one") (result i32) (i32.const 1))
)

(assert_return (invoke "one") (i32.const 1))

;; (assert_return (invoke "one") (i32.const 1))

(;
  (assert_trap (invoke "one") "unreachable")
  (; nested ;)
  (assert_trap (invoke "one") "unreachable")
;)

(module quote "(assert_return (invoke \"one\") (i32.const 1))" "\")(")

(assert_invalid
  (module (func (result i32) (i64.const 0)))
  "type mismatch"
)

(assert_return (invoke "one") (either (i32.const 1) (i32.const 2)))
