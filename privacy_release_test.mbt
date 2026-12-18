///|
test "privacy joint QIs detect singleton although each marginal has duplicates" {
  let table = @moonbit-hackathon.parse_csv(
    "age,area,secret\n20,N,private-A\n20,S,private-B\n30,N,private-C\n30,S,private-D",
  )
  let plan = @moonbit-hackathon.KReleasePlan::new(
    ["age", "area"],
    ["age", "area"],
    2,
    4,
  )
  let result = plan.release(table)
  assert_false(result.is_released())
  assert_eq(result.reason(), "no_rows_remaining")
  assert_eq(result.small_groups(), 4)
  assert_eq(result.suppressed_rows(), 4)
  assert_eq(result.csv(), None)
  assert_false(result.report().contains("private"))
  assert_false(result.report().contains("age"))
}

///|
test "privacy suppression budget blocks whole export then permits selected columns" {
  let table = @moonbit-hackathon.parse_csv(
    "age,area,secret\n20,N,private-A\n20,N,private-B\n30,S,private-C",
  )
  let denied = @moonbit-hackathon.KReleasePlan::new(
    ["age", "area"],
    ["age", "area"],
    2,
    0,
  ).release(table)
  assert_eq(denied.reason(), "suppression_budget_exceeded")
  assert_eq(denied.csv(), None)
  let released = @moonbit-hackathon.KReleasePlan::new(
    ["age", "area"],
    ["area", "age"],
    2,
    1,
  ).release(table)
  assert_true(released.is_released())
  assert_eq(released.released_rows(), 2)
  assert_eq(released.suppressed_rows(), 1)
  assert_eq(released.min_released_group(), 2)
  assert_eq(released.csv(), Some("area,age\r\nN,20\r\nN,20"))
  assert_eq(table.get(2, 2), Some("private-C"))
}

///|
test "privacy tuple keys cannot collide through delimiter characters" {
  let table = @moonbit-hackathon.parse_csv("a,b\nx|y,z\nx,y|z")
  let result = @moonbit-hackathon.KReleasePlan::new(
    ["a", "b"],
    ["a", "b"],
    2,
    2,
  ).release(table)
  assert_eq(result.reason(), "no_rows_remaining")
  assert_eq(result.small_groups(), 2)
}

///|
test "privacy structural and configuration failures never produce output" {
  let plan = @moonbit-hackathon.KReleasePlan::new(["q"], ["q"], 2, 2)
  for csv in ["", "q,q\na,a\na,a", "q,x\na\na,b", "q,x\n,a\n,b", "x\na\na"] {
    let outcome = plan.release(@moonbit-hackathon.parse_csv(csv))
    assert_false(outcome.is_released())
    assert_eq(outcome.csv(), None)
  }
  let table = @moonbit-hackathon.parse_csv("q,x\na,b\na,c")
  for
    bad in [
      @moonbit-hackathon.KReleasePlan::new([], ["q"], 2, 0),
      @moonbit-hackathon.KReleasePlan::new(["q"], ["q"], 1, 0),
      @moonbit-hackathon.KReleasePlan::new(["q"], ["q"], 2, -1),
      @moonbit-hackathon.KReleasePlan::new(["q", "q"], ["q"], 2, 0),
      @moonbit-hackathon.KReleasePlan::new(["q"], ["q", "q"], 2, 0),
      @moonbit-hackathon.KReleasePlan::new(["q"], ["x"], 2, 0),
      @moonbit-hackathon.KReleasePlan::new(["q"], ["q", "absent"], 2, 0),
    ] {
    assert_eq(bad.release(table).csv(), None)
  }
}

///|
test "privacy Unicode and embedded newlines round trip only public fields" {
  let table = @moonbit-hackathon.parse_csv(
    "q,note,secret\n\"东北\n区\",\"a,b\",private1\n\"东北\n区\",\"a\"\"b\",private2",
  )
  let outcome = @moonbit-hackathon.KReleasePlan::new(["q"], ["q", "note"], 2, 0).release(
    table,
  )
  match outcome.csv() {
    None => assert_true(false)
    Some(csv) => {
      let output = @moonbit-hackathon.parse_csv(csv)
      assert_eq(output.get(0, 0), Some("东北\n区"))
      assert_eq(output.get(0, 1), Some("a,b"))
      assert_eq(output.get(1, 1), Some("a\"b"))
      assert_false(csv.contains("private"))
    }
  }
}

///|
test "privacy released output satisfies k under the same QIs without more suppression" {
  for k in 2..<5 {
    let table = @moonbit-hackathon.parse_csv(
      "q,v\na,1\na,2\na,3\nb,4\nb,5\nb,6\nb,7\nc,8",
    )
    let plan = @moonbit-hackathon.KReleasePlan::new(["q"], ["q", "v"], k, 8)
    match plan.release(table).csv() {
      None => assert_true(false)
      Some(csv) => {
        let recheck = @moonbit-hackathon.KReleasePlan::new(
          ["q"],
          ["q", "v"],
          k,
          0,
        ).release(@moonbit-hackathon.parse_csv(csv))
        assert_true(recheck.is_released())
        assert_eq(recheck.suppressed_rows(), 0)
        assert_true(recheck.min_released_group() >= k)
      }
    }
  }
}

///|
test "privacy two individually k anonymous releases can intersect to single subjects" {
  let a = @moonbit-hackathon.linkage_snapshot(
    @moonbit-hackathon.parse_csv("id,age\nu1,20\nu2,20\nu3,30\nu4,30"),
    "id",
    ["age"],
  )
  // Deliberately reorder records: alignment must use subject IDs, not row order.
  let b = @moonbit-hackathon.linkage_snapshot(
    @moonbit-hackathon.parse_csv("id,area\nu4,S\nu2,S\nu1,N\nu3,N"),
    "id",
    ["area"],
  )
  match (a, b) {
    (Some(left), Some(right)) => {
      let audit = @moonbit-hackathon.audit_composition(left, right, 2)
      assert_false(audit.is_allowed())
      assert_eq(audit.individually_below_k(), 0)
      assert_eq(audit.intersection_below_k(), 4)
      assert_eq(audit.minimum_intersection(), 1)
      assert_false(audit.report().contains("u1"))
      assert_false(audit.report().contains("age"))
    }
    _ => assert_true(false)
  }
}

///|
test "privacy composition preserves a common partition and rejects population mismatch" {
  let a = @moonbit-hackathon.linkage_snapshot(
    @moonbit-hackathon.parse_csv("id,q\nu1,A\nu2,A"),
    "id",
    ["q"],
  )
  let b = @moonbit-hackathon.linkage_snapshot(
    @moonbit-hackathon.parse_csv("id,q\nu2,B\nu1,B"),
    "id",
    ["q"],
  )
  let different = @moonbit-hackathon.linkage_snapshot(
    @moonbit-hackathon.parse_csv("id,q\nu1,A\nu3,A"),
    "id",
    ["q"],
  )
  match (a, b, different) {
    (Some(left), Some(right), Some(other)) => {
      assert_true(
        @moonbit-hackathon.audit_composition(left, right, 2).is_allowed(),
      )
      assert_eq(
        @moonbit-hackathon.audit_composition(left, right, 2).minimum_intersection(),
        2,
      )
      assert_eq(
        @moonbit-hackathon.audit_composition(left, other, 2).status(),
        "population_mismatch",
      )
      assert_eq(
        @moonbit-hackathon.audit_composition(left, right, 1).status(),
        "invalid_k",
      )
    }
    _ => assert_true(false)
  }
}

///|
test "privacy snapshot rejects repeated people and incomplete declared inputs" {
  for
    csv in [
      "id,q\nu1,A\nu1,A", "id,q\nu1,", "id,q\n,A", "id,q\nu1", "id,q,q\nu1,A,A",
      "id,q",
    ] {
    match
      @moonbit-hackathon.linkage_snapshot(
        @moonbit-hackathon.parse_csv(csv),
        "id",
        ["q"],
      ) {
      None => ()
      Some(_) => assert_true(false)
    }
  }
}

///|
test "privacy composition agrees with a brute force oracle for 256 partition pairs" {
  // All binary partitions of four people, paired independently. The oracle
  // counts peers directly, rather than using implementation maps or tuple keys.
  for a in 0..<16 {
    for b in 0..<16 {
      let left_values : Array[String] = []
      let right_values : Array[String] = []
      let mut left_csv = "id,q"
      let mut right_csv = "id,q"
      let mut divisor = 1
      for i in 0..<4 {
        let x = (a / divisor % 2).to_string()
        let y = (b / divisor % 2).to_string()
        left_values.push(x)
        right_values.push(y)
        left_csv = left_csv + "\nu\{i}," + x
        right_csv = right_csv + "\nu\{i}," + y
        divisor = divisor * 2
      }
      let mut below = 0
      let mut minimum = 4
      for i in 0..<4 {
        let mut peers = 0
        for j in 0..<4 {
          if left_values[i] == left_values[j] &&
            right_values[i] == right_values[j] {
            peers = peers + 1
          }
        }
        if peers < 2 {
          below = below + 1
        }
        if peers < minimum {
          minimum = peers
        }
      }
      match
        (
          @moonbit-hackathon.linkage_snapshot(
            @moonbit-hackathon.parse_csv(left_csv),
            "id",
            ["q"],
          ),
          @moonbit-hackathon.linkage_snapshot(
            @moonbit-hackathon.parse_csv(right_csv),
            "id",
            ["q"],
          ),
        ) {
        (Some(left), Some(right)) => {
          let result = @moonbit-hackathon.audit_composition(left, right, 2)
          assert_eq(result.intersection_below_k(), below)
          assert_eq(result.minimum_intersection(), minimum)
          assert_eq(result.is_allowed(), below == 0)
        }
        _ => assert_true(false)
      }
    }
  }
}

///|
test "privacy release plan copies caller arrays instead of changing with them" {
  let qi = ["q"]
  let output = ["q"]
  let plan = @moonbit-hackathon.KReleasePlan::new(qi, output, 2, 0)
  qi[0] = "secret"
  output.push("secret")
  let result = plan.release(
    @moonbit-hackathon.parse_csv("q,secret\na,private-1\na,private-2"),
  )
  assert_eq(result.csv(), Some("q\r\na\r\na"))
}
