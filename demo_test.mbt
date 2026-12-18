// Pins the demo report so `moon run examples/masking` cannot silently rot.

///|
fn demo_has(haystack : String, needle : String) -> Bool {
  match haystack.find(needle) {
    Some(_) => true
    None => false
  }
}

///|
test "demo report walks through every stage" {
  let report = @moonbit-hackathon.demo_masking_report()
  assert_true(demo_has(report, "1. 原始数据"))
  assert_true(demo_has(report, "2. 结构校验"))
  assert_true(demo_has(report, "3. 严格脱敏"))
  assert_true(demo_has(report, "4. 令牌化"))
  assert_true(demo_has(report, "5. 还原"))
}

///|
test "demo report flags the ragged row with its source line" {
  let report = @moonbit-hackathon.demo_masking_report()
  assert_true(demo_has(report, "问题数：1"))
  assert_true(demo_has(report, "第 5 行"))
  assert_true(demo_has(report, "row has 2 cells but header declares 3"))
}

///|
test "demo report masks valid values and leaves the placeholder alone" {
  let report = @moonbit-hackathon.demo_masking_report()
  assert_true(demo_has(report, "138****5678"))
  // The placeholder is not a phone number, so strict mode must not mask it.
  assert_true(demo_has(report, "n/a"))
  assert_true(demo_has(report, "全部合规：否"))
}

///|
test "demo report keeps repeated values on one token and restores them" {
  let report = @moonbit-hackathon.demo_masking_report()
  assert_true(demo_has(report, "PHONE-1"))
  assert_true(demo_has(report, "PHONE-2"))
  // Restore happens after tokenization, so the original number is still present.
  assert_true(demo_has(report, "13900001111"))
}
