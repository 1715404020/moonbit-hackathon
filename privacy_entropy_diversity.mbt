// Entropy l-diversity release: a dominance-resistant strengthening of
// distinct l-diversity for tabular microdata.
//
// Distinct l-diversity only counts how many different sensitive values a
// quasi-identifier class contains. A class of records split 3/1 still has two
// distinct values and passes l=2, yet an attacker with mild background
// knowledge can guess the majority value with high confidence. Entropy
// l-diversity instead requires the class's sensitive-value distribution to
// carry at least log2(l) bits of Shannon entropy, which such a dominated
// class fails.
//
// MoonBit's Double exposes no logarithm and this package is dependency-free,
// so the check uses an exact integer equivalent of H >= log2(l):
//
//     n^n >= l^n * prod_i (n_i ^ n_i)
//
// where n is the class size and n_i the frequency of each distinct sensitive
// value. Both sides are computed with BigInt via exponentiation by squaring,
// so the decision is exact, deterministic and free of floating point. This is
// the classic entropy l-diversity condition (Machanavajjhala et al., 2007),
// not a new algorithm; it does not imply t-closeness or any legal standard.
//
// Fail-closed and leak-free, matching the rest of the package: a blocked
// result never carries a source table, cell contents, headers, partial output,
// or any reversible mapping; reports contain stable status codes and counts.

///|
/// A release plan enforcing joint quasi-identifier k-anonymity AND entropy
/// l-diversity on a sensitive column. `k` counts records per class; `l` is the
/// entropy level, so each released class must carry at least log2(l) bits of
/// sensitive-value entropy. `sensitive_column` drives the check and does not
/// have to be exported. The caller selects all relevant quasi-identifiers and
/// excludes direct identifiers.
pub struct EntropyLDiversityPlan {
  quasi_columns : Array[String]
  output_columns : Array[String]
  sensitive_column : String
  k : Int32
  l : Int32
  max_suppressed : Int32
}

///|
/// Build a plan. Configuration is validated by `release`, without throwing.
pub fn EntropyLDiversityPlan::new(
  quasi_columns : Array[String],
  output_columns : Array[String],
  sensitive_column : String,
  k : Int32,
  l : Int32,
  max_suppressed : Int32,
) -> EntropyLDiversityPlan {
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
/// Power by squaring. Only BigInt multiplication is required, so this stays
/// exact for the large intermediate values the entropy check produces.
fn big_pow(base : BigInt, exp : Int32) -> BigInt {
  let mut result = BigInt::from_int(1)
  let mut b = base
  let mut e = exp
  while e > 0 {
    if e % 2 == 1 {
      result = result * b
    }
    b = b * b
    e = e / 2
  }
  result
}

///|
/// True when the sensitive-value frequencies in `counts` give the class at
/// least log2(l) bits of Shannon entropy, decided exactly through
/// n^n >= l^n * prod(n_i^n_i). `counts` maps each distinct sensitive value to
/// its frequency within one quasi-identifier class.
fn class_has_entropy_diversity(counts : Map[String, Int32], l : Int32) -> Bool {
  let mut n = 0
  let mut distinct = 0
  for _, c in counts {
    n = n + c
    distinct = distinct + 1
  }
  // Entropy is at most log2(distinct); reject impossible levels before
  // constructing large BigInt powers.
  if distinct < l {
    return false
  }
  let lhs = big_pow(BigInt::from_int(n), n)
  let mut rhs = big_pow(BigInt::from_int(l), n)
  for _, c in counts {
    rhs = rhs * big_pow(BigInt::from_int(c), c)
  }
  !(lhs < rhs)
}

///|
/// Fail-closed release of an already parsed table. A class is suppressed when
/// it holds fewer than k records OR when its sensitive-value entropy is below
/// log2(l); no class is kept only partially. The suppression budget covers
/// both suppression reasons. Blank quasi-identifier or sensitive values,
/// ragged rows, duplicate/missing/blank headers and an empty dataset block the
/// whole export.
///
/// Reuses `LDiversityOutcome`: `non_diverse_groups` counts classes that pass k
/// but fail the entropy check, and `min_released_diversity` reports the
/// smallest number of distinct sensitive values among released classes (a
/// lower bound that entropy l-diversity guarantees to be at least l).
pub fn EntropyLDiversityPlan::release(
  self : EntropyLDiversityPlan,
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
  // Collect each record's sensitive value under its joint quasi-identifier
  // key; the per-value frequency map is built per class below.
  let group_values : Map[String, Array[String]] = Map([])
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
    let arr = group_values.get_or_default(key, [])
    arr.push(sens)
    group_values[key] = arr
    keys.push(key)
  }
  // Decide each class once: below k, below entropy, or released.
  let processed : Map[String, Bool] = Map([])
  let key_ok : Map[String, Bool] = Map([])
  let mut small_groups = 0
  let mut non_diverse = 0
  let mut suppressed = 0
  let mut minimum = n + 1
  let mut min_diversity = n + 1
  for key in keys {
    if !processed.contains(key) {
      processed[key] = true
      let arr = group_values.get_or_default(key, [])
      let size = arr.length()
      let counts : Map[String, Int32] = Map([])
      let mut distinct = 0
      for v in arr {
        let cur = counts.get_or_default(v, 0)
        if cur == 0 {
          distinct = distinct + 1
        }
        counts[v] = cur + 1
      }
      if size < self.k {
        key_ok[key] = false
        small_groups = small_groups + 1
        suppressed = suppressed + size
      } else if !class_has_entropy_diversity(counts, self.l) {
        key_ok[key] = false
        non_diverse = non_diverse + 1
        suppressed = suppressed + size
      } else {
        key_ok[key] = true
        if size < minimum {
          minimum = size
        }
        if distinct < min_diversity {
          min_diversity = distinct
        }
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
  let all_rows = table.rows()
  let rows : Array[Array[String]] = []
  for i in 0..<n {
    if key_ok.get_or_default(keys[i], false) {
      let row : Array[String] = []
      for j in output_indices {
        row.push(all_rows[i][j])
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
