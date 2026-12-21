///|
test "l-diversity suppresses a k anonymous but homogeneous class" {
  // The homogeneity attack that plain k-anonymity misses: four records share
  // age 20, so k=2 is satisfied, but they all share one disease. With l=2 the
  // class must be suppressed even though it is large enough.
  let table = @moonbit-hackathon.parse_csv(
    "age,disease\n20,flu\n20,flu\n20,flu\n20,flu",
  )
  let plan = @moonbit-hackathon.LDiversityPlan::new(
    ["age"],
    ["age", "disease"],
    "disease",
    2,
    2,
    4,
  )
  let result = plan.release(table)
  assert_false(result.is_released())
  assert_eq(result.reason(), "no_rows_remaining")
  assert_eq(result.small_groups(), 0)
  assert_eq(result.non_diverse_groups(), 1)
  assert_eq(result.suppressed_rows(), 4)
  assert_eq(result.csv(), None)
}

///|
test "l-diversity releases a class with enough distinct sensitive values" {
  let table = @moonbit-hackathon.parse_csv(
    "age,disease\n20,flu\n20,flu\n20,cold\n20,cold",
  )
  let plan = @moonbit-hackathon.LDiversityPlan::new(
    ["age"],
    ["age", "disease"],
    "disease",
    2,
    2,
    4,
  )
  let result = plan.release(table)
  assert_true(result.is_released())
  assert_eq(result.released_rows(), 4)
  assert_eq(result.suppressed_rows(), 0)
  assert_eq(result.small_groups(), 0)
  assert_eq(result.non_diverse_groups(), 0)
  assert_eq(result.min_released_group(), 4)
  assert_eq(result.min_released_diversity(), 2)
}

///|
test "l-diversity suppression budget blocks the whole export" {
  // Group a has two records with two distinct values (passes); group b has two
  // records with one distinct value (fails l=2). Budget 0 refuses the export.
  let table = @moonbit-hackathon.parse_csv("q,s\na,x\na,y\nb,p\nb,p")
  let denied = @moonbit-hackathon.LDiversityPlan::new(
    ["q"],
    ["q", "s"],
    "s",
    2,
    2,
    0,
  ).release(table)
  assert_eq(denied.reason(), "suppression_budget_exceeded")
  assert_eq(denied.csv(), None)
  assert_eq(denied.non_diverse_groups(), 1)
  assert_eq(denied.suppressed_rows(), 2)
  let allowed = @moonbit-hackathon.LDiversityPlan::new(
    ["q"],
    ["q", "s"],
    "s",
    2,
    2,
    2,
  ).release(table)
  assert_true(allowed.is_released())
  assert_eq(allowed.released_rows(), 2)
  assert_eq(allowed.suppressed_rows(), 2)
  assert_eq(allowed.csv(), Some("q,s\r\na,x\r\na,y"))
}

///|
test "l-diversity enforces diversity on a sensitive column that is not exported" {
  // The sensitive column s drives the diversity check but is not in the output;
  // only q is released. Group a is homogeneous and suppressed, group b passes.
  let table = @moonbit-hackathon.parse_csv("q,s\na,x\na,x\nb,y\nb,z")
  let result = @moonbit-hackathon.LDiversityPlan::new(
    ["q"],
    ["q"],
    "s",
    2,
    2,
    2,
  ).release(table)
  assert_true(result.is_released())
  assert_eq(result.released_rows(), 2)
  assert_eq(result.non_diverse_groups(), 1)
  assert_eq(result.min_released_diversity(), 2)
  assert_eq(result.csv(), Some("q\r\nb\r\nb"))
}

///|
test "l-diversity blocks a blank sensitive value" {
  let table = @moonbit-hackathon.parse_csv("q,s\na,x\na,")
  let result = @moonbit-hackathon.LDiversityPlan::new(
    ["q"],
    ["q", "s"],
    "s",
    2,
    2,
    2,
  ).release(table)
  assert_false(result.is_released())
  assert_eq(result.reason(), "blank_sensitive_value")
  assert_eq(result.csv(), None)

  // Distinct Unicode whitespace values must not satisfy l by appearing different.
  let unicode_blank = @moonbit-hackathon.parse_csv(
    "q,s\na,\u{00A0}\na,\u{2003}",
  )
  let unicode_result = @moonbit-hackathon.LDiversityPlan::new(
    ["q"],
    ["q", "s"],
    "s",
    2,
    2,
    2,
  ).release(unicode_blank)
  assert_false(unicode_result.is_released())
  assert_eq(unicode_result.reason(), "blank_sensitive_value")
  assert_eq(unicode_result.csv(), None)
}

///|
test "l-diversity blocks a missing sensitive column" {
  let table = @moonbit-hackathon.parse_csv("q,other\na,x\na,y")
  let result = @moonbit-hackathon.LDiversityPlan::new(
    ["q"],
    ["q", "other"],
    "s",
    2,
    2,
    2,
  ).release(table)
  assert_false(result.is_released())
  assert_eq(result.reason(), "missing_sensitive_column")
  assert_eq(result.csv(), None)
}

///|
test "l-diversity rejects an invalid l" {
  let table = @moonbit-hackathon.parse_csv("q,s\na,x\na,y")
  let zero = @moonbit-hackathon.LDiversityPlan::new(
    ["q"],
    ["q", "s"],
    "s",
    2,
    0,
    2,
  )
  assert_eq(zero.release(table).reason(), "invalid_plan")
  let neg = @moonbit-hackathon.LDiversityPlan::new(
    ["q"],
    ["q", "s"],
    "s",
    2,
    -1,
    2,
  )
  assert_eq(neg.release(table).reason(), "invalid_plan")
}

///|
test "l-diversity report never contains sensitive values or column names" {
  let table = @moonbit-hackathon.parse_csv(
    "age,disease\n20,flu\n20,flu\n20,flu\n20,flu",
  )
  let result = @moonbit-hackathon.LDiversityPlan::new(
    ["age"],
    ["age", "disease"],
    "disease",
    2,
    2,
    4,
  ).release(table)
  let report = result.report()
  assert_false(report.contains("flu"))
  assert_false(report.contains("disease"))
  assert_false(report.contains("age"))
  assert_false(report.contains("20"))
}

///|
test "l-diversity plan copies caller arrays instead of changing with them" {
  let qi = ["q"]
  let output = ["q", "s"]
  let plan = @moonbit-hackathon.LDiversityPlan::new(qi, output, "s", 2, 2, 2)
  qi[0] = "secret"
  output.push("secret")
  let result = plan.release(@moonbit-hackathon.parse_csv("q,s\na,x\na,y"))
  assert_true(result.is_released())
  assert_eq(result.csv(), Some("q,s\r\na,x\r\na,y"))
}

///|
test "l-diversity released output satisfies k and l without new suppression" {
  // Group a: four records {x,y,x,y}, two distinct values, released. Group b:
  // four records all {p}, one distinct value, suppressed. Re-releasing the
  // output with zero budget must need no further suppression.
  let table = @moonbit-hackathon.parse_csv(
    "q,s\na,x\na,y\na,x\na,y\nb,p\nb,p\nb,p\nb,p",
  )
  match
    @moonbit-hackathon.LDiversityPlan::new(["q"], ["q", "s"], "s", 2, 2, 4)
    .release(table)
    .csv() {
    None => assert_true(false)
    Some(csv) => {
      let recheck = @moonbit-hackathon.LDiversityPlan::new(
        ["q"],
        ["q", "s"],
        "s",
        2,
        2,
        0,
      ).release(@moonbit-hackathon.parse_csv(csv))
      assert_true(recheck.is_released())
      assert_eq(recheck.suppressed_rows(), 0)
      assert_true(recheck.min_released_diversity() >= 2)
      assert_true(recheck.min_released_group() >= 2)
    }
  }
}

///|
test "l-diversity structural and configuration failures never produce output" {
  let table = @moonbit-hackathon.parse_csv("q,s\na,x\na,y")
  for
    plan in [
      @moonbit-hackathon.LDiversityPlan::new([], ["q"], "s", 2, 2, 0),
      @moonbit-hackathon.LDiversityPlan::new(["q"], ["q"], "s", 1, 2, 0),
      @moonbit-hackathon.LDiversityPlan::new(["q"], ["q"], "", 2, 2, 0),
      @moonbit-hackathon.LDiversityPlan::new(["q", "q"], ["q"], "s", 2, 2, 0),
      @moonbit-hackathon.LDiversityPlan::new(
        ["q"],
        ["q", "absent"],
        "s",
        2,
        2,
        0,
      ),
    ] {
    assert_eq(plan.release(table).csv(), None)
  }
  for csv in ["", "q,s\na", "q,s\na,x\na,y,z", "q,s\n,q\na,x", "q,s\na,x\na"] {
    let outcome = @moonbit-hackathon.LDiversityPlan::new(
      ["q"],
      ["q", "s"],
      "s",
      2,
      2,
      2,
    ).release(@moonbit-hackathon.parse_csv(csv))
    assert_false(outcome.is_released())
    assert_eq(outcome.csv(), None)
  }
}

///|
test "l-diversity agrees with a brute force oracle for 256 small tables" {
  // Four records, each with a quasi-identifier in {a,b} and a sensitive value
  // in {x,y}; k=2, l=2 and a budget large enough never to block. The oracle
  // groups by QI and counts distinct sensitive values directly, rather than
  // using the implementation's maps or tuple keys.
  for qi_mask in 0..<16 {
    for s_mask in 0..<16 {
      let qi_values : Array[String] = []
      let s_values : Array[String] = []
      let mut csv = "q,s"
      let mut divisor = 1
      for _ in 0..<4 {
        let q = if qi_mask / divisor % 2 == 1 { "b" } else { "a" }
        let s = if s_mask / divisor % 2 == 1 { "y" } else { "x" }
        qi_values.push(q)
        s_values.push(s)
        csv = csv + "\n" + q + "," + s
        divisor = divisor * 2
      }
      let mut expected = 0
      for q in ["a", "b"] {
        let mut size = 0
        let mut has_x = false
        let mut has_y = false
        for i in 0..<4 {
          if qi_values[i] == q {
            size = size + 1
            if s_values[i] == "x" {
              has_x = true
            }
            if s_values[i] == "y" {
              has_y = true
            }
          }
        }
        let distinct = (if has_x { 1 } else { 0 }) + (if has_y { 1 } else { 0 })
        if size >= 2 && distinct >= 2 {
          expected = expected + size
        }
      }
      let result = @moonbit-hackathon.LDiversityPlan::new(
        ["q"],
        ["q", "s"],
        "s",
        2,
        2,
        4,
      ).release(@moonbit-hackathon.parse_csv(csv))
      assert_eq(result.released_rows(), expected)
      assert_eq(result.is_released(), expected > 0)
    }
  }
}
