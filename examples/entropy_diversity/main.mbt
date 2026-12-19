///|
fn main {
  // Entirely synthetic records. No actual names, diagnoses or identities.
  // The age=20 group is balanced {flu,flu,cold,cold}; the age=30 group is
  // dominated {flu,flu,flu,cold}. Both hold two distinct values, so distinct
  // l-diversity (l=2) releases both. Only the balanced group reaches
  // log2(2)=1 bit of entropy, so entropy l-diversity (l=2) suppresses the
  // dominated one even though it also has two distinct values.
  let source = @datakit.parse_csv(
    "age,disease\n20,flu\n20,flu\n20,cold\n20,cold\n30,flu\n30,flu\n30,flu\n30,cold",
  )
  println(
    "# 1. distinct l-diversity releases both groups (two distinct values each)",
  )
  let distinct = @datakit.LDiversityPlan::new(
    ["age"],
    ["age", "disease"],
    "disease",
    2,
    2,
    8,
  ).release(source)
  println(distinct.report())
  println("csv_present=\{distinct.csv() is Some(_)}")
  println(
    "# 2. entropy l-diversity suppresses the dominated age=30 group (~0.81 bits < 1)",
  )
  let entropy = @datakit.EntropyLDiversityPlan::new(
    ["age"],
    ["age", "disease"],
    "disease",
    2,
    2,
    4,
  ).release(source)
  println(entropy.report())
  match entropy.csv() {
    Some(csv) => println(csv)
    None => println("NO OUTPUT")
  }
  println(
    "# 3. a homogeneous group fails entropy l-diversity entirely (0 bits)",
  )
  let homogeneous = @datakit.EntropyLDiversityPlan::new(
    ["age"],
    ["age", "disease"],
    "disease",
    2,
    2,
    8,
  ).release(@datakit.parse_csv("age,disease\n20,flu\n20,flu\n20,flu\n20,flu"))
  println(homogeneous.report())
  println("csv_present=\{homogeneous.csv() is Some(_)}")
}
