// Contract tests for the two-release composition analysis that are not
// covered by privacy_release_test.mbt or privacy_release_properties_test.mbt:
// status strings, repeated/blank subject rejection, individually-below-k
// counting, and report privacy boundaries in both outcomes.

///|
test "composition status distinguishes allowed from intersection_below_k" {
  let left = @moonbit-hackathon.linkage_snapshot(
    @moonbit-hackathon.parse_csv("id,age\nu1,20\nu2,20\nu3,30\nu4,30"),
    "id",
    ["age"],
  )
  let right = @moonbit-hackathon.linkage_snapshot(
    @moonbit-hackathon.parse_csv("id,area\nu1,N\nu2,S\nu3,N\nu4,S"),
    "id",
    ["area"],
  )
  match (left, right) {
    (Some(a), Some(b)) => {
      let blocked = @moonbit-hackathon.audit_composition(a, b, 2)
      assert_eq(blocked.status(), "intersection_below_k")
      assert_false(blocked.is_allowed())
      let common_left = @moonbit-hackathon.linkage_snapshot(
        @moonbit-hackathon.parse_csv("id,q\nu1,A\nu2,A"),
        "id",
        ["q"],
      )
      let common_right = @moonbit-hackathon.linkage_snapshot(
        @moonbit-hackathon.parse_csv("id,q\nu2,B\nu1,B"),
        "id",
        ["q"],
      )
      match (common_left, common_right) {
        (Some(cl), Some(cr)) => {
          let allowed = @moonbit-hackathon.audit_composition(cl, cr, 2)
          assert_eq(allowed.status(), "allowed")
          assert_true(allowed.is_allowed())
        }
        _ => assert_true(false)
      }
    }
    _ => assert_true(false)
  }
}

///|
test "composition rejects repeated and blank subject identifiers" {
  let repeated = @moonbit-hackathon.linkage_snapshot(
    @moonbit-hackathon.parse_csv("id,q\nu1,A\nu1,B"),
    "id",
    ["q"],
  )
  match repeated {
    None => ()
    Some(_) => assert_true(false)
  }
  let empty = @moonbit-hackathon.linkage_snapshot(
    @moonbit-hackathon.parse_csv("id,q\n,A\nu2,A"),
    "id",
    ["q"],
  )
  match empty {
    None => ()
    Some(_) => assert_true(false)
  }
  let whitespace = @moonbit-hackathon.linkage_snapshot(
    @moonbit-hackathon.parse_csv("id,q\n  ,A\nu2,A"),
    "id",
    ["q"],
  )
  match whitespace {
    None => ()
    Some(_) => assert_true(false)
  }
}

///|
test "composition counts individually below k releases separately" {
  let left = @moonbit-hackathon.linkage_snapshot(
    @moonbit-hackathon.parse_csv("id,q\nu1,A\nu2,A\nu3,B"),
    "id",
    ["q"],
  )
  let right = @moonbit-hackathon.linkage_snapshot(
    @moonbit-hackathon.parse_csv("id,area\nu1,S\nu2,S\nu3,S"),
    "id",
    ["area"],
  )
  match (left, right) {
    (Some(a), Some(b)) => {
      let audit = @moonbit-hackathon.audit_composition(a, b, 2)
      assert_eq(audit.individually_below_k(), 1)
      assert_eq(audit.intersection_below_k(), 1)
      assert_eq(audit.minimum_intersection(), 1)
      assert_false(audit.is_allowed())
      assert_eq(audit.status(), "intersection_below_k")
    }
    _ => assert_true(false)
  }
}

///|
test "composition report keeps only aggregate counts in both outcomes" {
  let left = @moonbit-hackathon.linkage_snapshot(
    @moonbit-hackathon.parse_csv("id,age\nu1,20\nu2,20\nu3,30\nu4,30"),
    "id",
    ["age"],
  )
  let right = @moonbit-hackathon.linkage_snapshot(
    @moonbit-hackathon.parse_csv("id,area\nu1,N\nu2,S\nu3,N\nu4,S"),
    "id",
    ["area"],
  )
  match (left, right) {
    (Some(a), Some(b)) => {
      let blocked = @moonbit-hackathon.audit_composition(a, b, 2).report()
      assert_true(blocked.contains("status=intersection_below_k"))
      assert_true(blocked.contains("subjects=4"))
      assert_false(blocked.contains("u1"))
      assert_false(blocked.contains("u4"))
      assert_false(blocked.contains("age"))
      assert_false(blocked.contains("area"))
    }
    _ => assert_true(false)
  }
  let cl = @moonbit-hackathon.linkage_snapshot(
    @moonbit-hackathon.parse_csv("id,q\nu1,A\nu2,A"),
    "id",
    ["q"],
  )
  let cr = @moonbit-hackathon.linkage_snapshot(
    @moonbit-hackathon.parse_csv("id,q\nu2,B\nu1,B"),
    "id",
    ["q"],
  )
  match (cl, cr) {
    (Some(a), Some(b)) => {
      let allowed = @moonbit-hackathon.audit_composition(a, b, 2).report()
      assert_true(allowed.contains("status=allowed"))
      assert_false(allowed.contains("u1"))
      assert_false(allowed.contains("u2"))
    }
    _ => assert_true(false)
  }
}
