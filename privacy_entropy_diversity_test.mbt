///|
test "entropy l-diversity suppresses a homogeneous class that k-anonymity allows" {
  // Four records share one quasi-identifier value and one sensitive value.
  // k=2 is satisfied, but the class has zero entropy, far below log2(2)=1.
  let table = @moonbit-hackathon.parse_csv("q,s\na,x\na,x\na,x\na,x")
  let result = @moonbit-hackathon.EntropyLDiversityPlan::new(
    ["q"],
    ["q", "s"],
    "s",
    2,
    2,
    4,
  ).release(table)
  assert_false(result.is_released())
  assert_eq(result.reason(), "no_rows_remaining")
  assert_eq(result.small_groups(), 0)
  assert_eq(result.non_diverse_groups(), 1)
  assert_eq(result.suppressed_rows(), 4)
  assert_eq(result.csv(), None)
}

///|
test "entropy l-diversity releases a perfectly balanced two-value class" {
  // Two x and two y: entropy is exactly 1 bit = log2(2), so l=2 passes.
  let table = @moonbit-hackathon.parse_csv("q,s\na,x\na,x\na,y\na,y")
  let result = @moonbit-hackathon.EntropyLDiversityPlan::new(
    ["q"],
    ["q", "s"],
    "s",
    2,
    2,
    4,
  ).release(table)
  assert_true(result.is_released())
  assert_eq(result.released_rows(), 4)
  assert_eq(result.suppressed_rows(), 0)
  assert_eq(result.non_diverse_groups(), 0)
  assert_eq(result.min_released_diversity(), 2)
}

///|
test "entropy l-diversity is strictly stronger than distinct on a dominated class" {
  // A 3:1 split has two distinct values, so distinct l-diversity with l=2
  // releases it; but its entropy is about 0.81 bits, below log2(2)=1, so
  // entropy l-diversity suppresses it. Same table, opposite decisions.
  let table = @moonbit-hackathon.parse_csv("q,s\na,x\na,x\na,x\na,y")
  let distinct = @moonbit-hackathon.LDiversityPlan::new(
    ["q"],
    ["q", "s"],
    "s",
    2,
    2,
    4,
  ).release(table)
  let entropy = @moonbit-hackathon.EntropyLDiversityPlan::new(
    ["q"],
    ["q", "s"],
    "s",
    2,
    2,
    4,
  ).release(table)
  assert_true(distinct.is_released())
  assert_eq(distinct.released_rows(), 4)
  assert_false(entropy.is_released())
  assert_eq(entropy.reason(), "no_rows_remaining")
  assert_eq(entropy.non_diverse_groups(), 1)
  assert_eq(entropy.small_groups(), 0)
}

///|
test "entropy l-diversity with l=1 gives no protection and releases a homogeneous class" {
  // log2(1)=0 and every class has at least zero entropy, so l=1 releases even
  // a fully homogeneous class. This documents that the parameter matters.
  let table = @moonbit-hackathon.parse_csv("q,s\na,x\na,x\na,x\na,x")
  let result = @moonbit-hackathon.EntropyLDiversityPlan::new(
    ["q"],
    ["q", "s"],
    "s",
    2,
    1,
    4,
  ).release(table)
  assert_true(result.is_released())
  assert_eq(result.released_rows(), 4)
  assert_eq(result.non_diverse_groups(), 0)
}

///|
test "entropy l-diversity passes the exact boundary when entropy equals log2 l" {
  // Four distinct sensitive values: entropy is exactly 2 bits = log2(4), so
  // l=4 passes at the boundary (integer check: 4^4 >= 4^4 * 1).
  let table = @moonbit-hackathon.parse_csv("q,s\na,p\na,q\na,r\na,t")
  let result = @moonbit-hackathon.EntropyLDiversityPlan::new(
    ["q"],
    ["q", "s"],
    "s",
    2,
    4,
    4,
  ).release(table)
  assert_true(result.is_released())
  assert_eq(result.released_rows(), 4)
  assert_eq(result.min_released_diversity(), 4)
}

///|
test "entropy l-diversity passes the non-power-of-two l=3 equality boundary" {
  // Three equally likely values have entropy exactly log2(3), so this is an
  // equality case for a threshold that is not an integer number of bits.
  let table = @moonbit-hackathon.parse_csv("q,s\na,x\na,y\na,z")
  let result = @moonbit-hackathon.EntropyLDiversityPlan::new(
    ["q"],
    ["q", "s"],
    "s",
    2,
    3,
    3,
  ).release(table)
  assert_true(result.is_released())
  assert_eq(result.released_rows(), 3)
  assert_eq(result.min_released_diversity(), 3)
}

///|
test "entropy l-diversity rejects distributions below the l=3 threshold" {
  // The 2:1:1 distribution has 1.5 bits, below log2(3) (~1.585); exactly,
  // 4^4=256 is smaller than 3^4 * 2^2 = 324.
  let table = @moonbit-hackathon.parse_csv("q,s\na,x\na,x\na,y\na,z")
  let result = @moonbit-hackathon.EntropyLDiversityPlan::new(
    ["q"],
    ["q", "s"],
    "s",
    2,
    3,
    4,
  ).release(table)
  assert_false(result.is_released())
  assert_eq(result.reason(), "no_rows_remaining")
  assert_eq(result.non_diverse_groups(), 1)
  assert_eq(result.suppressed_rows(), 4)
  assert_eq(result.csv(), None)

  // Even a balanced two-value class has at most log2(2) bits, below log2(3).
  let binary = @moonbit-hackathon.parse_csv("q,s\na,x\na,x\na,y\na,y")
  let binary_result = @moonbit-hackathon.EntropyLDiversityPlan::new(
    ["q"],
    ["q", "s"],
    "s",
    2,
    3,
    4,
  ).release(binary)
  assert_false(binary_result.is_released())
  assert_eq(binary_result.reason(), "no_rows_remaining")
  assert_eq(binary_result.non_diverse_groups(), 1)
  assert_eq(binary_result.csv(), None)
}

///|
test "entropy l-diversity keeps a larger balanced BigInt boundary exact" {
  // Sixteen occurrences of each value give exactly one bit of entropy at n=32.
  let mut csv = "q,s"
  for _ in 0..<16 {
    csv = csv + "\na,x"
  }
  for _ in 0..<16 {
    csv = csv + "\na,y"
  }
  let result = @moonbit-hackathon.EntropyLDiversityPlan::new(
    ["q"],
    ["q", "s"],
    "s",
    2,
    2,
    32,
  ).release(@moonbit-hackathon.parse_csv(csv))
  assert_true(result.is_released())
  assert_eq(result.released_rows(), 32)
  assert_eq(result.min_released_group(), 32)
  assert_eq(result.min_released_diversity(), 2)
}

///|
test "entropy l-diversity suppression budget blocks the whole export" {
  // Group a is balanced (passes); group b is homogeneous (fails l=2). Budget 0
  // refuses the export; budget 4 releases only group a.
  let table = @moonbit-hackathon.parse_csv("q,s\na,x\na,y\nb,p\nb,p")
  let denied = @moonbit-hackathon.EntropyLDiversityPlan::new(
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
  let allowed = @moonbit-hackathon.EntropyLDiversityPlan::new(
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
test "entropy l-diversity enforces the check on a sensitive column that is not exported" {
  let table = @moonbit-hackathon.parse_csv("q,s\na,x\na,x\nb,y\nb,z")
  let result = @moonbit-hackathon.EntropyLDiversityPlan::new(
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
  assert_eq(result.csv(), Some("q\r\nb\r\nb"))
}

///|
test "entropy l-diversity blocks blank sensitive values and missing columns" {
  let blank = @moonbit-hackathon.EntropyLDiversityPlan::new(
    ["q"],
    ["q", "s"],
    "s",
    2,
    2,
    2,
  ).release(@moonbit-hackathon.parse_csv("q,s\na,x\na,"))
  assert_eq(blank.reason(), "blank_sensitive_value")
  assert_eq(blank.csv(), None)
  // Two distinct Unicode whitespace code points cannot masquerade as diversity.
  let unicode_blank = @moonbit-hackathon.parse_csv(
    "q,s\na,\u{00A0}\na,\u{2003}",
  )
  let unicode_result = @moonbit-hackathon.EntropyLDiversityPlan::new(
    ["q"],
    ["q", "s"],
    "s",
    2,
    2,
    2,
  ).release(unicode_blank)
  assert_eq(unicode_result.reason(), "blank_sensitive_value")
  assert_eq(unicode_result.csv(), None)
  let missing = @moonbit-hackathon.EntropyLDiversityPlan::new(
    ["q"],
    ["q", "other"],
    "s",
    2,
    2,
    2,
  ).release(@moonbit-hackathon.parse_csv("q,other\na,x\na,y"))
  assert_eq(missing.reason(), "missing_sensitive_column")
  assert_eq(missing.csv(), None)
}

///|
test "entropy l-diversity rejects an invalid l" {
  let table = @moonbit-hackathon.parse_csv("q,s\na,x\na,y")
  let zero = @moonbit-hackathon.EntropyLDiversityPlan::new(
    ["q"],
    ["q", "s"],
    "s",
    2,
    0,
    2,
  )
  assert_eq(zero.release(table).reason(), "invalid_plan")
  let neg = @moonbit-hackathon.EntropyLDiversityPlan::new(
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
test "entropy l-diversity report never contains sensitive values or column names" {
  let table = @moonbit-hackathon.parse_csv(
    "age,disease\n20,flu\n20,flu\n20,flu\n20,flu",
  )
  let result = @moonbit-hackathon.EntropyLDiversityPlan::new(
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
test "entropy l-diversity plan copies caller arrays instead of changing with them" {
  let qi = ["q"]
  let output = ["q", "s"]
  let plan = @moonbit-hackathon.EntropyLDiversityPlan::new(
    qi, output, "s", 2, 2, 2,
  )
  qi[0] = "secret"
  output.push("secret")
  let result = plan.release(@moonbit-hackathon.parse_csv("q,s\na,x\na,y"))
  assert_true(result.is_released())
  assert_eq(result.csv(), Some("q,s\r\na,x\r\na,y"))
}

///|
test "entropy l-diversity released output satisfies k and entropy without new suppression" {
  // Group a is balanced (released); group b is homogeneous (suppressed).
  // Re-releasing the output with zero budget must need no further suppression.
  let table = @moonbit-hackathon.parse_csv(
    "q,s\na,x\na,y\na,x\na,y\nb,p\nb,p\nb,p\nb,p",
  )
  match
    @moonbit-hackathon.EntropyLDiversityPlan::new(
      ["q"],
      ["q", "s"],
      "s",
      2,
      2,
      4,
    )
    .release(table)
    .csv() {
    None => assert_true(false)
    Some(csv) => {
      let recheck = @moonbit-hackathon.EntropyLDiversityPlan::new(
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
test "entropy l-diversity structural and configuration failures never produce output" {
  let table = @moonbit-hackathon.parse_csv("q,s\na,x\na,y")
  for
    plan in [
      @moonbit-hackathon.EntropyLDiversityPlan::new([], ["q"], "s", 2, 2, 0),
      @moonbit-hackathon.EntropyLDiversityPlan::new(["q"], ["q"], "s", 1, 2, 0),
      @moonbit-hackathon.EntropyLDiversityPlan::new(["q"], ["q"], "", 2, 2, 0),
      @moonbit-hackathon.EntropyLDiversityPlan::new(
        ["q", "q"],
        ["q"],
        "s",
        2,
        2,
        0,
      ),
      @moonbit-hackathon.EntropyLDiversityPlan::new(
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
    let outcome = @moonbit-hackathon.EntropyLDiversityPlan::new(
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
test "entropy l-diversity agrees with a brute force oracle for 256 small tables" {
  // Four records, each with a quasi-identifier in {a,b} and a sensitive value
  // in {x,y}; k=2, l=2 and a budget large enough never to block. The oracle
  // regroups by QI, recounts each value's frequency and applies the integer
  // entropy condition with small-int arithmetic, independent of the
  // implementation's BigInt path.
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
        let mut fx = 0
        let mut fy = 0
        for i in 0..<4 {
          if qi_values[i] == q {
            size = size + 1
            if s_values[i] == "x" {
              fx = fx + 1
            }
            if s_values[i] == "y" {
              fy = fy + 1
            }
          }
        }
        if size >= 2 {
          let mut lhs = 1
          let mut t = 0
          while t < size {
            lhs = lhs * size
            t = t + 1
          }
          let mut rhs = 1
          t = 0
          while t < size {
            rhs = rhs * 2
            t = t + 1
          }
          if fx > 0 {
            t = 0
            while t < fx {
              rhs = rhs * fx
              t = t + 1
            }
          }
          if fy > 0 {
            t = 0
            while t < fy {
              rhs = rhs * fy
              t = t + 1
            }
          }
          if lhs >= rhs {
            expected = expected + size
          }
        }
      }
      let result = @moonbit-hackathon.EntropyLDiversityPlan::new(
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
