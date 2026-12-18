// Independent direct-counting reference for suppression, not a tuple-map oracle.

///|
test "privacy release matches direct peer counts across 4374 policy cases" {
  for pattern in 0..<243 {
    let values : Array[String] = []
    let mut csv = "q,secret"
    let mut divisor = 1
    for i in 0..<5 {
      let value = (pattern / divisor % 3).to_string()
      values.push(value)
      csv = csv + "\n" + value + ",private-\{i}"
      divisor = divisor * 3
    }
    let table = @moonbit-hackathon.parse_csv(csv)
    for k in 2..<5 {
      let mut suppressed = 0
      let mut minimum = 5
      let mut small_groups = 0
      let mut expected_csv = "q"
      for i in 0..<5 {
        let mut peers = 0
        let mut first = true
        for j in 0..<5 {
          if values[j] == values[i] {
            peers = peers + 1
            if j < i {
              first = false
            }
          }
        }
        if peers < k {
          suppressed = suppressed + 1
          if first {
            small_groups = small_groups + 1
          }
        } else {
          expected_csv = expected_csv + "\r\n" + values[i]
          if peers < minimum {
            minimum = peers
          }
        }
      }
      for budget in 0..<6 {
        let result = @moonbit-hackathon.KReleasePlan::new(
          ["q"],
          ["q"],
          k,
          budget,
        ).release(table)
        assert_eq(result.input_rows(), 5)
        assert_eq(result.suppressed_rows(), suppressed)
        assert_eq(result.small_groups(), small_groups)
        if suppressed > budget {
          assert_eq(result.reason(), "suppression_budget_exceeded")
          assert_eq(result.csv(), None)
          assert_eq(result.released_rows(), 0)
        } else if suppressed == 5 {
          assert_eq(result.reason(), "no_rows_remaining")
          assert_eq(result.csv(), None)
        } else {
          assert_true(result.is_released())
          assert_eq(result.csv(), Some(expected_csv))
          assert_eq(result.released_rows(), 5 - suppressed)
          assert_eq(result.min_released_group(), minimum)
        }
        assert_false(result.report().contains("private-"))
        assert_eq(table.get(0, 1), Some("private-0"))
      }
    }
  }
}

///|
test "privacy snapshot remains independent of subsequent source mutation" {
  let source = @moonbit-hackathon.parse_csv("id,q\nu1,A\nu2,A")
  let left = @moonbit-hackathon.linkage_snapshot(source, "id", ["q"])
  let right = @moonbit-hackathon.linkage_snapshot(source, "id", ["q"])
  source.rows()[0][0] = "changed-subject"
  source.rows()[0][1] = "changed-group"
  source.headers()[1] = "changed-header"
  match (left, right) {
    (Some(a), Some(b)) => {
      assert_true(@moonbit-hackathon.audit_composition(a, b, 2).is_allowed())
      assert_eq(
        @moonbit-hackathon.audit_composition(a, b, 2).minimum_intersection(),
        2,
      )
    }
    _ => assert_true(false)
  }
}

///|
test "privacy snapshot rejects invalid column declarations" {
  let source = @moonbit-hackathon.parse_csv("id,q\nu1,A\nu2,A")
  for columns in [[], ["id"], ["q", "q"], ["missing"]] {
    match @moonbit-hackathon.linkage_snapshot(source, "id", columns) {
      None => ()
      Some(_) => assert_true(false)
    }
  }
  match @moonbit-hackathon.linkage_snapshot(source, "absent", ["q"]) {
    None => ()
    Some(_) => assert_true(false)
  }
}

///|
test "privacy joint tuple treats colons lengths and supplementary Unicode distinctly" {
  let source = @moonbit-hackathon.parse_csv(
    "a,b\n1:,2:3\n1,:2:3\n😀,文\n😀,文",
  )
  let result = @moonbit-hackathon.KReleasePlan::new(
    ["a", "b"],
    ["a", "b"],
    2,
    2,
  ).release(source)
  assert_eq(result.suppressed_rows(), 2)
  assert_eq(result.small_groups(), 2)
  assert_eq(result.csv(), Some("a,b\r\n😀,文\r\n😀,文"))
}
