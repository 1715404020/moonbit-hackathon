// Distinct l-diversity release: a k-anonymity upgrade for tabular microdata.
//
// k-anonymity alone guarantees that each quasi-identifier equivalence class
// holds at least k records, but it says nothing about the spread of a
// sensitive attribute inside a class. A class of k records that all share one
// sensitive value (a homogeneity attack) still lets an attacker who learns the
// target's quasi-identifier values infer that sensitive value with certainty.
//
// This module enforces, in addition to k, that every released class contains at
// least `l` DISTINCT values of a declared sensitive column. It is the classic
// distinct l-diversity condition; it does not claim entropy l-diversity,
// recursive (c,l)-diversity, t-closeness, or any legal anonymization standard.
//
// Fail-closed and leak-free, matching the rest of the package: a blocked result
// never carries a source table, cell contents, headers, partial output, or any
// reversible mapping; reports contain stable status codes and counts only.

///|
/// A release plan enforcing joint quasi-identifier k-anonymity AND distinct
/// l-diversity on a sensitive column. `k` counts records per class; `l` counts
/// distinct sensitive values per released class. `sensitive_column` names the
/// attribute whose within-class diversity is enforced; it does NOT have to be
/// exported (the caller decides which columns appear in the output). The caller
/// is responsible for selecting all relevant quasi-identifiers and for
/// excluding direct identifiers.
pub struct LDiversityPlan {
  quasi_columns : Array[String]
  output_columns : Array[String]
  sensitive_column : String
  k : Int32
  l : Int32
  max_suppressed : Int32
}

///|
/// Build a plan. Configuration is validated by `release`, without throwing.
pub fn LDiversityPlan::new(
  quasi_columns : Array[String],
  output_columns : Array[String],
  sensitive_column : String,
  k : Int32,
  l : Int32,
  max_suppressed : Int32,
) -> LDiversityPlan {
  {
    quasi_columns: quasi_columns.copy(),
    output_columns: output_columns.copy(),
    sensitive_column,
    k,
    l,
    max_suppressed,
  }
}

///|
/// The sensitive column name this plan was built with. Echoed back for caller
/// bookkeeping only; it is not a cell value and never appears in a report.
pub fn LDiversityPlan::sensitive_column(self : LDiversityPlan) -> String {
  self.sensitive_column
}

///|
/// Numeric audit only. An unsuccessful outcome never holds a source table,
/// cell contents, headers, partial output, or reversible mapping.
pub struct LDiversityOutcome {
  reason : String
  csv : String?
  input_rows : Int32
  released_rows : Int32
  suppressed_rows : Int32
  small_groups : Int32
  non_diverse_groups : Int32
  min_released_group : Int32
  min_released_diversity : Int32
}

///|
pub fn LDiversityOutcome::is_released(self : LDiversityOutcome) -> Bool {
  self.reason == "released"
}

///|
/// Stable diagnostic code, never interpolated source text.
pub fn LDiversityOutcome::reason(self : LDiversityOutcome) -> String {
  self.reason
}

///|
/// Some only after structural checks, k-anonymity checks, l-diversity checks
/// and the suppression-budget check all pass.
pub fn LDiversityOutcome::csv(self : LDiversityOutcome) -> String? {
  self.csv
}

///|
pub fn LDiversityOutcome::input_rows(self : LDiversityOutcome) -> Int32 {
  self.input_rows
}

///|
pub fn LDiversityOutcome::released_rows(self : LDiversityOutcome) -> Int32 {
  self.released_rows
}

///|
pub fn LDiversityOutcome::suppressed_rows(self : LDiversityOutcome) -> Int32 {
  self.suppressed_rows
}

///|
/// Classes suppressed purely for being smaller than k.
pub fn LDiversityOutcome::small_groups(self : LDiversityOutcome) -> Int32 {
  self.small_groups
}

///|
/// Classes that satisfy k but hold fewer than l distinct sensitive values, and
/// are therefore suppressed. Mutually exclusive with `small_groups`: a class
/// below k is counted once, as small.
pub fn LDiversityOutcome::non_diverse_groups(self : LDiversityOutcome) -> Int32 {
  self.non_diverse_groups
}

///|
pub fn LDiversityOutcome::min_released_group(self : LDiversityOutcome) -> Int32 {
  self.min_released_group
}

///|
/// Smallest number of distinct sensitive values among released classes. Zero
/// when nothing is released. Always >= l on a successful release.
pub fn LDiversityOutcome::min_released_diversity(
  self : LDiversityOutcome,
) -> Int32 {
  self.min_released_diversity
}

///|
pub fn LDiversityOutcome::report(self : LDiversityOutcome) -> String {
  "status=" +
  self.reason +
  "; input_rows=\{self.input_rows}; released_rows=\{self.released_rows}" +
  "; suppressed_rows=\{self.suppressed_rows}; small_groups=\{self.small_groups}" +
  "; non_diverse_groups=\{self.non_diverse_groups}" +
  "; min_released_group=\{self.min_released_group}" +
  "; min_released_diversity=\{self.min_released_diversity}"
}

///|
fn blocked_diverse(reason : String, rows : Int32) -> LDiversityOutcome {
  {
    reason,
    csv: None,
    input_rows: rows,
    released_rows: 0,
    suppressed_rows: 0,
    small_groups: 0,
    non_diverse_groups: 0,
    min_released_group: 0,
    min_released_diversity: 0,
  }
}

///|
/// Fail-closed release of an already parsed table. A class is suppressed when
/// it holds fewer than k records OR fewer than l distinct sensitive values; no
/// class is kept only partially. Blank quasi-identifier or sensitive values,
/// ragged rows, duplicate/missing/blank headers and an empty dataset all block
/// the whole export. Does not certify CSV syntax or anonymity outside the
/// declared quasi-identifiers and the single declared sensitive column.
pub fn LDiversityPlan::release(
  self : LDiversityPlan,
  table : CsvTable,
) -> LDiversityOutcome {
  let n = table.row_count()
  if self.k < 2 ||
    self.l < 1 ||
    self.max_suppressed < 0 ||
    self.quasi_columns.is_empty() ||
    self.output_columns.is_empty() ||
    text_is_blank(self.sensitive_column) {
    return blocked_diverse("invalid_plan", n)
  }
  if duplicate_names(self.quasi_columns) || duplicate_names(self.output_columns) {
    return blocked_diverse("duplicate_plan_column", n)
  }
  let headers = table.headers()
  if headers.is_empty() || headers.any(text_is_blank) {
    return blocked_diverse("empty_header", n)
  }
  if duplicate_names(headers) {
    return blocked_diverse("duplicate_header", n)
  }
  let qi : Array[Int32] = []
  for name in self.quasi_columns {
    match headers.search(name) {
      None => return blocked_diverse("missing_quasi_column", n)
      Some(index) => qi.push(index)
    }
    if !self.output_columns.contains(name) {
      return blocked_diverse("quasi_column_not_exported", n)
    }
  }
  let sensitive_index = match headers.search(self.sensitive_column) {
    None => return blocked_diverse("missing_sensitive_column", n)
    Some(index) => index
  }
  let output_indices : Array[Int32] = []
  for name in self.output_columns {
    match headers.search(name) {
      None => return blocked_diverse("missing_output_column", n)
      Some(index) => output_indices.push(index)
    }
  }
  if n == 0 {
    return blocked_diverse("empty_dataset", n)
  }
  // Group by the joint quasi-identifier tuple and, per group, count records and
  // distinct sensitive values. The seen-pair map makes the distinct count exact
  // without storing any value in an outcome or report.
  let groups : Map[String, Int32] = Map([])
  let distinct : Map[String, Int32] = Map([])
  let seen : Map[String, Bool] = Map([])
  let keys : Array[String] = []
  for row in table.rows() {
    if row.length() != headers.length() {
      return blocked_diverse("ragged_row", n)
    }
    for index in qi {
      if text_is_blank(row[index]) {
        return blocked_diverse("blank_quasi_value", n)
      }
    }
    let sens = row[sensitive_index]
    if text_is_blank(sens) {
      return blocked_diverse("blank_sensitive_value", n)
    }
    let key = privacy_tuple(row, qi)
    groups[key] = groups.get_or_default(key, 0) + 1
    let pair = privacy_tuple([key, sens], [0, 1])
    if !seen.contains(pair) {
      seen[pair] = true
      distinct[key] = distinct.get_or_default(key, 0) + 1
    }
    keys.push(key)
  }
  let mut small_groups = 0
  let mut non_diverse = 0
  let mut suppressed = 0
  let mut minimum = n + 1
  let mut min_diversity = n + 1
  for key, size in groups {
    let d = distinct.get_or_default(key, 0)
    if size < self.k {
      small_groups = small_groups + 1
      suppressed = suppressed + size
    } else if d < self.l {
      non_diverse = non_diverse + 1
      suppressed = suppressed + size
    } else {
      if size < minimum {
        minimum = size
      }
      if d < min_diversity {
        min_diversity = d
      }
    }
  }
  let remaining = n - suppressed
  let minimum = if remaining == 0 { 0 } else { minimum }
  let min_diversity = if remaining == 0 { 0 } else { min_diversity }
  let reason = if suppressed > self.max_suppressed {
    "suppression_budget_exceeded"
  } else if remaining == 0 {
    "no_rows_remaining"
  } else {
    "released"
  }
  if reason != "released" {
    return {
      reason,
      csv: None,
      input_rows: n,
      released_rows: 0,
      suppressed_rows: suppressed,
      small_groups,
      non_diverse_groups: non_diverse,
      min_released_group: 0,
      min_released_diversity: 0,
    }
  }
  let rows : Array[Array[String]] = []
  for i in 0..<n {
    let key = keys[i]
    let size = groups.get_or_default(key, 0)
    let d = distinct.get_or_default(key, 0)
    if size >= self.k && d >= self.l {
      let row : Array[String] = []
      for j in output_indices {
        row.push(table.rows()[i][j])
      }
      rows.push(row)
    }
  }
  {
    reason,
    csv: Some(serialize_csv({ headers: self.output_columns.copy(), rows, })),
    input_rows: n,
    released_rows: remaining,
    suppressed_rows: suppressed,
    small_groups,
    non_diverse_groups: non_diverse,
    min_released_group: minimum,
    min_released_diversity: min_diversity,
  }
}
