// Tests for format validators and policy-driven masking.

///|
test "format validators accept real values and reject junk" {
  assert_true(@moonbit-hackathon.is_cn_mobile("13812345678"))
  assert_eq(@moonbit-hackathon.is_cn_mobile("abcdefghijk"), false)
  assert_eq(@moonbit-hackathon.is_cn_mobile("1381234567"), false)
  assert_true(@moonbit-hackathon.is_cn_id_card("123456199001011234"))
  assert_eq(@moonbit-hackathon.is_cn_id_card("12345619900101123"), false)
  assert_true(@moonbit-hackathon.is_email("guo@example.com"))
  assert_eq(@moonbit-hackathon.is_email("@example.com"), false)
  assert_eq(@moonbit-hackathon.is_email("n/a"), false)
  assert_true(@moonbit-hackathon.is_bank_card("6222021234567890"))
  assert_eq(@moonbit-hackathon.is_bank_card("622202123456"), false)
  assert_true(@moonbit-hackathon.is_ipv4("192.168.1.1"))
  assert_eq(@moonbit-hackathon.is_ipv4("256.1.1.1"), false)
  assert_eq(@moonbit-hackathon.is_ipv4("192.168.1"), false)
  assert_true(@moonbit-hackathon.is_cn_license_plate("粤B12345"))
  assert_eq(@moonbit-hackathon.is_cn_license_plate("B12345"), false)
  assert_true(@moonbit-hackathon.is_passport("E12345678"))
  assert_eq(@moonbit-hackathon.is_passport("12345678"), false)
}

///|
test "extended maskers keep the useful tail" {
  assert_eq(
    @moonbit-hackathon.mask_bank_card("6222021234567890"),
    "************7890",
  )
  assert_eq(@moonbit-hackathon.mask_ipv4("192.168.1.1"), "192.168.*.*")
  assert_eq(@moonbit-hackathon.mask_passport("E12345678"), "E1******8")
  assert_eq(@moonbit-hackathon.mask_license_plate("粤B12345"), "粤B*****")
  assert_eq(
    @moonbit-hackathon.mask_address("广东省深圳市南山区科技园"),
    "广东省深圳市******",
  )
}

///|
test "policy masks every valid cell of a declared column" {
  let rules = [
    @moonbit-hackathon.MaskRule::new(
      "phone",
      "mobile",
      fn(s) { @moonbit-hackathon.is_cn_mobile(s) },
      fn(s) { @moonbit-hackathon.mask_phone(s) },
    ),
  ]
  let policy = @moonbit-hackathon.MaskPolicy::new(rules)
  let table = @moonbit-hackathon.parse_csv(
    "name,phone\n郭隆隆,13812345678\n李四,\n王五,13900001111",
  )
  let outcome = policy.apply(table)
  assert_eq(outcome.table().get(0, 1), Some("138****5678"))
  assert_eq(outcome.table().get(1, 1), Some(""))
  assert_eq(outcome.table().get(2, 1), Some("139****1111"))
  assert_eq(outcome.masked_cells(), 2)
  assert_eq(outcome.audit().length(), 1)
  assert_eq(outcome.audit()[0].masked(), 2)
  assert_eq(outcome.audit()[0].blank(), 1)
  assert_eq(outcome.audit()[0].invalid(), 0)
  assert_true(outcome.is_clean())
}

///|
test "strict policy refuses to mask a value that fails its validator" {
  let rules = [
    @moonbit-hackathon.MaskRule::new(
      "phone",
      "mobile",
      fn(s) { @moonbit-hackathon.is_cn_mobile(s) },
      fn(s) { @moonbit-hackathon.mask_phone(s) },
    ),
  ]
  let policy = @moonbit-hackathon.MaskPolicy::new(rules).with_strict()
  let table = @moonbit-hackathon.parse_csv(
    "name,phone\n郭隆隆,13812345678\n李四,n/a",
  )
  let outcome = policy.apply(table)
  assert_true(policy.is_strict())
  assert_eq(outcome.table().get(0, 1), Some("138****5678"))
  assert_eq(outcome.table().get(1, 1), Some("n/a"))
  assert_eq(outcome.audit()[0].masked(), 1)
  assert_eq(outcome.audit()[0].invalid(), 1)
  assert_eq(outcome.is_clean(), false)
}

///|
test "lenient policy masks anyway but still records the mismatch" {
  let rules = [
    @moonbit-hackathon.MaskRule::new(
      "phone",
      "mobile",
      fn(s) { @moonbit-hackathon.is_cn_mobile(s) },
      fn(s) { @moonbit-hackathon.mask_phone(s) },
    ),
  ]
  let policy = @moonbit-hackathon.MaskPolicy::new(rules)
  let table = @moonbit-hackathon.parse_csv("name,phone\n李四,n/a")
  let outcome = policy.apply(table)
  assert_eq(outcome.audit()[0].invalid(), 1)
  assert_eq(outcome.audit()[0].masked(), 1)
  assert_eq(outcome.is_clean(), false)
}

///|
test "policy reports a column the table does not have" {
  let rules = [
    @moonbit-hackathon.MaskRule::new(
      "email",
      "email",
      fn(s) { @moonbit-hackathon.is_email(s) },
      fn(s) { @moonbit-hackathon.mask_email(s) },
    ),
  ]
  let policy = @moonbit-hackathon.MaskPolicy::new(rules)
  let outcome = policy.apply(@moonbit-hackathon.parse_csv("name\n郭隆隆"))
  assert_eq(outcome.audit()[0].missing(), true)
  assert_eq(outcome.is_clean(), false)
}

///|
test "mask_cell reports why a value was left alone" {
  let rule = @moonbit-hackathon.MaskRule::new(
    "phone",
    "mobile",
    fn(s) { @moonbit-hackathon.is_cn_mobile(s) },
    fn(s) { @moonbit-hackathon.mask_phone(s) },
  )
  let blank = @moonbit-hackathon.mask_cell(rule, "   ", false)
  assert_eq(blank.applied(), false)
  assert_eq(blank.reason(), "blank")
  let ok = @moonbit-hackathon.mask_cell(rule, "13812345678", true)
  assert_eq(ok.applied(), true)
  assert_eq(ok.value(), "138****5678")
  assert_eq(ok.reason(), "")
}

///|
test "audit report never echoes an original value" {
  let rules = [
    @moonbit-hackathon.MaskRule::new(
      "phone",
      "mobile",
      fn(s) { @moonbit-hackathon.is_cn_mobile(s) },
      fn(s) { @moonbit-hackathon.mask_phone(s) },
    ),
  ]
  let policy = @moonbit-hackathon.MaskPolicy::new(rules)
  let outcome = policy.apply(@moonbit-hackathon.parse_csv("phone\n13812345678"))
  let report = outcome.report_markdown()
  assert_eq(report.find("13812345678"), None)
  assert_eq(report.find("138"), None)
  match report.find("phone") {
    Some(_) => ()
    None => assert_false(true)
  }
  match report.find("mobile") {
    Some(_) => ()
    None => assert_false(true)
  }
}

///|
test "id card checksum rejects a typo that the shape check accepts" {
  // Shape-only: both pass.
  assert_true(@moonbit-hackathon.is_cn_id_card("11010519491231002X"))
  assert_true(@moonbit-hackathon.is_cn_id_card("123456199001011234"))
  // Checksum: only the genuinely valid ones pass.
  assert_true(@moonbit-hackathon.is_cn_id_card_checksum("11010519491231002X"))
  assert_true(@moonbit-hackathon.is_cn_id_card_checksum("11010519491231002x"))
  assert_true(@moonbit-hackathon.is_cn_id_card_checksum("123456199001011233"))
  assert_eq(
    @moonbit-hackathon.is_cn_id_card_checksum("123456199001011234"),
    false,
  )
  assert_eq(
    @moonbit-hackathon.is_cn_id_card_checksum("12345619900101123"),
    false,
  )
}

///|
test "bank card luhn rejects a typo that the digit count accepts" {
  assert_true(@moonbit-hackathon.is_bank_card("4532015112830366"))
  assert_true(@moonbit-hackathon.is_bank_card("4532015112830367"))
  assert_true(@moonbit-hackathon.is_bank_card_luhn("4532015112830366"))
  assert_eq(@moonbit-hackathon.is_bank_card_luhn("4532015112830367"), false)
  assert_eq(@moonbit-hackathon.is_bank_card_luhn("1234"), false)
}

///|
test "policy can use the checksum validators" {
  let rules = [
    @moonbit-hackathon.MaskRule::new(
      "id",
      "id-card",
      fn(s) { @moonbit-hackathon.is_cn_id_card_checksum(s) },
      fn(s) { @moonbit-hackathon.mask_id_card(s) },
    ),
    @moonbit-hackathon.MaskRule::new(
      "card",
      "bank",
      fn(s) { @moonbit-hackathon.is_bank_card_luhn(s) },
      fn(s) { @moonbit-hackathon.mask_bank_card(s) },
    ),
  ]
  let policy = @moonbit-hackathon.MaskPolicy::new(rules).with_strict()
  let table = @moonbit-hackathon.parse_csv(
    "id,card\n11010519491231002X,4532015112830366\n123456199001011234,4532015112830367",
  )
  let outcome = policy.apply(table)
  assert_eq(outcome.table().get(0, 0), Some("110105**********2X"))
  assert_eq(outcome.table().get(0, 1), Some("************0366"))
  // Both cells on the second row fail their checksum and stay untouched.
  assert_eq(outcome.table().get(1, 0), Some("123456199001011234"))
  assert_eq(outcome.table().get(1, 1), Some("4532015112830367"))
  assert_eq(outcome.audit()[0].masked(), 1)
  assert_eq(outcome.audit()[0].invalid(), 1)
  assert_eq(outcome.audit()[1].masked(), 1)
  assert_eq(outcome.audit()[1].invalid(), 1)
  assert_eq(outcome.is_clean(), false)
}

///|
test "policy reports duplicate target headers and masks neither copy" {
  let rule = @moonbit-hackathon.MaskRule::new(
    "phone",
    "mobile",
    fn(s) { @moonbit-hackathon.is_cn_mobile(s) },
    fn(s) { @moonbit-hackathon.mask_phone(s) },
  )
  let table = @moonbit-hackathon.parse_csv(
    "phone,phone\n13812345678,13900001111",
  )
  let outcome = @moonbit-hackathon.MaskPolicy::new([rule]).apply(table)
  assert_eq(outcome.table().get(0, 0), Some("13812345678"))
  assert_eq(outcome.table().get(0, 1), Some("13900001111"))
  assert_true(outcome.audit()[0].ambiguous())
  assert_false(outcome.is_clean())
  assert_true(outcome.report_markdown().contains("duplicate columns"))
}

///|
test "legacy mask_column silently keeps the table when the column is missing" {
  // Documented limitation: the legacy entry point cannot report a missing
  // column; MaskPolicy::apply plus audit().missing() is the check-aware path.
  let table = @moonbit-hackathon.parse_csv("name,phone\nAlice,13812345678")
  let untouched = @moonbit-hackathon.mask_column(table, "absent", fn(
    s : String,
  ) -> String {
    s + "!"
  })
  assert_eq(untouched.get(0, 0), Some("Alice"))
  assert_eq(untouched.get(0, 1), Some("13812345678"))
  let present = @moonbit-hackathon.mask_column(table, "phone", fn(
    s : String,
  ) -> String {
    @moonbit-hackathon.mask_phone(s)
  })
  assert_eq(present.get(0, 1), Some("138****5678"))
}
