///|
fn main {
  // Entirely synthetic records. No actual names, phone numbers or identities.
  let source = @datakit.parse_csv(
    "age,area,internal_note\n20,N,private-A\n20,N,private-B\n30,S,private-C",
  )
  let blocked = @datakit.KReleasePlan::new(
    ["age", "area"],
    ["age", "area"],
    2,
    0,
  ).release(source)
  println("# 1. A rare joint group exceeds the suppression budget")
  println(blocked.report())
  println("csv_present=\{blocked.csv() is Some(_)}")
  let released = @datakit.KReleasePlan::new(
    ["age", "area"],
    ["age", "area"],
    2,
    1,
  ).release(source)
  println("# 2. Allow one suppressed row; export only declared columns")
  println(released.report())
  match released.csv() {
    Some(csv) => println(csv)
    None => println("NO OUTPUT")
  }
  println(
    "# 3. Two individually 2-anonymous partitions intersect to singletons",
  )
  let left = @datakit.linkage_snapshot(
    @datakit.parse_csv("id,age\nu1,20\nu2,20\nu3,30\nu4,30"),
    "id",
    ["age"],
  )
  let right = @datakit.linkage_snapshot(
    @datakit.parse_csv("id,area\nu4,S\nu2,S\nu1,N\nu3,N"),
    "id",
    ["area"],
  )
  match (left, right) {
    (Some(a), Some(b)) => println(@datakit.audit_composition(a, b, 2).report())
    _ => println("INVALID SYNTHETIC FIXTURE")
  }
}
