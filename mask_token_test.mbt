// Tests for reversible tokenization.

///|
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

///|
test "tokenize then restore round-trips the column" {
  let table = @moonbit-hackathon.parse_csv(
    "name,phone\n郭隆隆,13812345678\n李四,13900001111\n王五,13812345678",
  )
  let tokens = @moonbit-hackathon.TokenMap::from_column("PHONE", table, "phone")
  match tokens.apply(table, "phone") {
    Some(tokenized) => {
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
    None => assert_false(true)
  }
}

///|
test "tokenization leaves blank cells and unknown values alone" {
  let table = @moonbit-hackathon.parse_csv(
    "name,phone\n甲,\n乙,13812345678\n丙,n/a",
  )
  let tokens = @moonbit-hackathon.TokenMap::from_column("PHONE", table, "phone")
  // n/a is a non-blank value, so it also gets a token.
  assert_eq(tokens.size(), 2)
  match tokens.apply(table, "phone") {
    Some(tokenized) => {
      assert_eq(tokenized.get(0, 1), Some(""))
      assert_eq(tokenized.get(1, 1), Some("PHONE-1"))
      assert_eq(tokenized.get(2, 1), Some("PHONE-2"))
    }
    None => assert_false(true)
  }
}

///|
test "token map on a missing column is empty and a no-op" {
  let table = @moonbit-hackathon.parse_csv("name\n甲")
  let tokens = @moonbit-hackathon.TokenMap::from_column("PHONE", table, "phone")
  assert_eq(tokens.size(), 0)
  match tokens.apply(table, "phone") {
    Some(applied) => assert_eq(applied.get(0, 0), Some("甲"))
    None => assert_false(true)
  }
}

///|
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

///|
test "token map round-trips through JSON" {
  let entries : Array[(String, String)] = [
    ("13812345678", "PHONE-1"),
    ("quote \" and backslash \\", "PHONE-2"),
    ("line\nbreak", "PHONE-3"),
    ("中文", "PHONE-4"),
    ("controls \u{0001}\u{0008}\u{000C}", "PHONE-5"),
  ]
  match @moonbit-hackathon.TokenMap::from_entries("PHONE", entries) {
    Some(m) => {
      let json = m.to_json()
      assert_true(json.contains("\\u0001"))
      assert_true(json.contains("\\u0008"))
      assert_true(json.contains("\\u000C"))
      match @moonbit-hackathon.TokenMap::from_json(json) {
        Some(back) => {
          assert_eq(back.prefix(), "PHONE")
          assert_eq(back.size(), 5)
          assert_eq(back.original_of("PHONE-1"), Some("13812345678"))
          assert_eq(
            back.original_of("PHONE-2"),
            Some("quote \" and backslash \\"),
          )
          assert_eq(back.original_of("PHONE-3"), Some("line\nbreak"))
          assert_eq(back.original_of("PHONE-4"), Some("中文"))
          assert_eq(
            back.original_of("PHONE-5"),
            Some("controls \u{0001}\u{0008}\u{000C}"),
          )
        }
        None => assert_false(true)
      }
    }
    None => assert_false(true)
  }
}

///|
test "from_json rejects malformed documents" {
  match @moonbit-hackathon.TokenMap::from_json("not json") {
    Some(_) => assert_false(true)
    None => ()
  }
  match
    @moonbit-hackathon.TokenMap::from_json(
      "{\"prefix\":\"P\",\"entries\":[[\"a\"]]}",
    ) {
    Some(_) => assert_false(true)
    None => ()
  }
  match
    @moonbit-hackathon.TokenMap::from_json(
      "{\"prefix\":\"P\",\"entries\":[[\"a\",\"b\"],]}",
    ) {
    Some(_) => assert_false(true)
    None => ()
  }
  match
    @moonbit-hackathon.TokenMap::from_json(
      "{\"prefix\":\"P\",\"entries\":[],\"extra\":1}",
    ) {
    Some(_) => assert_false(true)
    None => ()
  }
  match
    @moonbit-hackathon.TokenMap::from_json(
      "{\"prefix\":\"P\n\",\"entries\":[]}",
    ) {
    Some(_) => assert_false(true)
    None => ()
  }
}

///|
test "token maps reject blank or duplicate originals and tokens" {
  for
    entries in [
      [("a", "P-1"), ("a", "P-2")],
      [("a", "P-1"), ("b", "P-1")],
      [("", "P-1")],
      [("  ", "P-1")],
      [("a", "")],
      [("a", " ")],
    ] {
    match @moonbit-hackathon.TokenMap::from_entries("P", entries) {
      Some(_) => assert_false(true)
      None => ()
    }
  }
  for
    json in [
      "{\"prefix\":\"P\",\"entries\":[[\"a\",\"P-1\"],[\"a\",\"P-2\"]]}", "{\"prefix\":\"P\",\"entries\":[[\"a\",\"P-1\"],[\"b\",\"P-1\"]]}",
      "{\"prefix\":\"P\",\"entries\":[[\"\",\"P-1\"]]}", "{\"prefix\":\"P\",\"entries\":[[\"a\",\" \"]]}",
    ] {
    match @moonbit-hackathon.TokenMap::from_json(json) {
      Some(_) => assert_false(true)
      None => ()
    }
  }
}

///|
test "apply rejects an unknown value that collides with a token" {
  let entries : Array[(String, String)] = [("secret", "P-1")]
  match @moonbit-hackathon.TokenMap::from_entries("P", entries) {
    Some(tokens) => {
      let table = @moonbit-hackathon.parse_csv("value\nP-1")
      match tokens.apply(table, "value") {
        Some(_) => assert_false(true)
        None => ()
      }
    }
    None => assert_false(true)
  }
}

///|
test "apply rejects a duplicated target header" {
  let table = @moonbit-hackathon.parse_csv(
    "phone,phone\n13812345678,13900001111",
  )
  let tokens = @moonbit-hackathon.TokenMap::from_column("P", table, "phone")
  match tokens.apply(table, "phone") {
    Some(_) => assert_false(true)
    None => ()
  }
}
