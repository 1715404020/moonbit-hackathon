// Tests for reversible tokenization.

test "token map gives one stable token per distinct value" {
  let table = @moonbit-hackathon.parse_csv(
    "name,phone\n郭隆隆,13812345678\n李四,13900001111\n王五,13812345678",
  )
  let tokens = @moonbit-hackathon.TokenMap::from_column("PHONE", table, "phone")
  assert_eq(tokens.prefix(), "PHONE")
  assert_eq(tokens.size(), 2)
  assert_eq(tokens.token_of("13812345678"), Some("PHONE-1"))
  assert_eq(tokens.token_of("13900001111"), Some("PHONE-2"))
  assert_eq(tokens.token_of("13700000000"), None)
  assert_eq(tokens.original_of("PHONE-2"), Some("13900001111"))
  assert_eq(tokens.original_of("PHONE-9"), None)
}

test "tokenize then restore round-trips the column" {
  let table = @moonbit-hackathon.parse_csv(
    "name,phone\n郭隆隆,13812345678\n李四,13900001111\n王五,13812345678",
  )
  let tokens = @moonbit-hackathon.TokenMap::from_column("PHONE", table, "phone")
  let tokenized = tokens.apply(table, "phone")
  assert_eq(tokenized.get(0, 1), Some("PHONE-1"))
  assert_eq(tokenized.get(1, 1), Some("PHONE-2"))
  // The repeated number keeps the same token, so grouping still works.
  assert_eq(tokenized.get(2, 1), Some("PHONE-1"))
  // Other columns are untouched.
  assert_eq(tokenized.get(0, 0), Some("郭隆隆"))
  let restored = tokens.restore(tokenized, "phone")
  assert_eq(restored.get(0, 1), Some("13812345678"))
  assert_eq(restored.get(1, 1), Some("13900001111"))
  assert_eq(restored.get(2, 1), Some("13812345678"))
}

test "tokenization leaves blank cells and unknown values alone" {
  let table = @moonbit-hackathon.parse_csv("name,phone\n甲,\n乙,13812345678\n丙,n/a")
  let tokens = @moonbit-hackathon.TokenMap::from_column("PHONE", table, "phone")
  // n/a is a non-blank value, so it also gets a token.
  assert_eq(tokens.size(), 2)
  let tokenized = tokens.apply(table, "phone")
  assert_eq(tokenized.get(0, 1), Some(""))
  assert_eq(tokenized.get(1, 1), Some("PHONE-1"))
  assert_eq(tokenized.get(2, 1), Some("PHONE-2"))
}

test "token map on a missing column is empty and a no-op" {
  let table = @moonbit-hackathon.parse_csv("name\n甲")
  let tokens = @moonbit-hackathon.TokenMap::from_column("PHONE", table, "phone")
  assert_eq(tokens.size(), 0)
  let applied = tokens.apply(table, "phone")
  assert_eq(applied.get(0, 0), Some("甲"))
}

test "token report carries no original value" {
  let table = @moonbit-hackathon.parse_csv("phone\n13812345678")
  let tokens = @moonbit-hackathon.TokenMap::from_column("PHONE", table, "phone")
  let report = tokens.report_markdown()
  assert_eq(report.find("13812345678"), None)
  assert_eq(report.find("138"), None)
  match report.find("PHONE") {
    Some(_) => ()
    None => assert_false(true)
  }
}
