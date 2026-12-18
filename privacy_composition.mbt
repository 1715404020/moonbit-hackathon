// Demonstrates linkage risk from composing releases on the SAME population.
// Identity labels are local assessment inputs, never public output columns.

///|
/// An assessment snapshot with one distinct subject per row. Constructed only
/// for analysis: stable IDs are NOT anonymized or safe to publish.
pub struct LinkageSnapshot {
  subject_ids : Array[String]
  group_keys : Array[String]
}

///|
/// Build a snapshot from a rectangular table. None for missing/duplicate
/// columns, blank identifiers/QIs, repeated subjects or an empty population.
/// This API intentionally refuses multiple rows per person.
pub fn linkage_snapshot(
  table : CsvTable,
  id_column : String,
  quasi_columns : Array[String],
) -> LinkageSnapshot? {
  let headers = table.headers()
  if headers.is_empty() ||
    headers.any(text_is_blank) ||
    duplicate_names(headers) ||
    quasi_columns.is_empty() ||
    duplicate_names(quasi_columns) ||
    table.row_count() == 0 {
    return None
  }
  let id_index = match headers.search(id_column) {
    None => return None
    Some(index) => index
  }
  let qi : Array[Int32] = []
  for name in quasi_columns {
    if name == id_column {
      return None
    }
    match headers.search(name) {
      None => return None
      Some(index) => qi.push(index)
    }
  }
  let ids : Array[String] = []
  let keys : Array[String] = []
  let seen : Map[String, Bool] = Map([])
  for row in table.rows() {
    if row.length() != headers.length() {
      return None
    }
    let id = row[id_index]
    if text_is_blank(id) || seen.contains(id) {
      return None
    }
    for index in qi {
      if text_is_blank(row[index]) {
        return None
      }
    }
    seen[id] = true
    ids.push(id)
    keys.push(privacy_tuple(row, qi))
  }
  Some({ subject_ids: ids, group_keys: keys, })
}

///|
/// Counts only: no person IDs, quasi-identifier values or group membership.
pub struct CompositionAudit {
  status : String
  subjects : Int32
  individually_below_k : Int32
  intersection_below_k : Int32
  minimum_intersection : Int32
}

///|
pub fn CompositionAudit::status(self : CompositionAudit) -> String {
  self.status
}

///|
pub fn CompositionAudit::is_allowed(self : CompositionAudit) -> Bool {
  self.status == "allowed"
}

///|
pub fn CompositionAudit::intersection_below_k(self : CompositionAudit) -> Int32 {
  self.intersection_below_k
}

///|
pub fn CompositionAudit::individually_below_k(self : CompositionAudit) -> Int32 {
  self.individually_below_k
}

///|
pub fn CompositionAudit::minimum_intersection(self : CompositionAudit) -> Int32 {
  self.minimum_intersection
}

///|
pub fn CompositionAudit::report(self : CompositionAudit) -> String {
  "status=" +
  self.status +
  "; subjects=\{self.subjects}" +
  "; individually_below_k=\{self.individually_below_k}" +
  "; intersection_below_k=\{self.intersection_below_k}" +
  "; minimum_intersection=\{self.minimum_intersection}"
}

///|
fn composition_invalid(status : String) -> CompositionAudit {
  {
    status,
    subjects: 0,
    individually_below_k: 0,
    intersection_below_k: 0,
    minimum_intersection: 0,
  }
}

///|
/// Intersect the equivalence classes of TWO releases aligned by local stable
/// subject IDs. Refuses different populations rather than silently discarding
/// missing people. This models an attacker with the declared linkage knowledge;
/// it is not a claim that an arbitrary public dataset can actually be linked.
pub fn audit_composition(
  left : LinkageSnapshot,
  right : LinkageSnapshot,
  k : Int32,
) -> CompositionAudit {
  if k < 2 {
    return composition_invalid("invalid_k")
  }
  if left.subject_ids.length() != right.subject_ids.length() {
    return composition_invalid("population_mismatch")
  }
  let right_indices : Map[String, Int32] = Map([])
  for i in 0..<right.subject_ids.length() {
    right_indices[right.subject_ids[i]] = i
  }
  let left_sizes : Map[String, Int32] = Map([])
  let right_sizes : Map[String, Int32] = Map([])
  let pair_sizes : Map[String, Int32] = Map([])
  let pairs : Array[String] = []
  let aligned_right : Array[String] = []
  for i in 0..<left.subject_ids.length() {
    let j = match right_indices.get(left.subject_ids[i]) {
      None => return composition_invalid("population_mismatch")
      Some(index) => index
    }
    let a = left.group_keys[i]
    let b = right.group_keys[j]
    let pair = privacy_tuple([a, b], [0, 1])
    left_sizes[a] = left_sizes.get_or_default(a, 0) + 1
    right_sizes[b] = right_sizes.get_or_default(b, 0) + 1
    pair_sizes[pair] = pair_sizes.get_or_default(pair, 0) + 1
    pairs.push(pair)
    aligned_right.push(b)
  }
  let n = left.subject_ids.length()
  let mut individual = 0
  let mut intersection = 0
  let mut minimum = n
  for i in 0..<n {
    if left_sizes.get_or_default(left.group_keys[i], 0) < k ||
      right_sizes.get_or_default(aligned_right[i], 0) < k {
      individual = individual + 1
    }
    let size = pair_sizes.get_or_default(pairs[i], 0)
    if size < k {
      intersection = intersection + 1
    }
    if size < minimum {
      minimum = size
    }
  }
  {
    status: if intersection == 0 {
      "allowed"
    } else {
      "intersection_below_k"
    },
    subjects: n,
    individually_below_k: individual,
    intersection_below_k: intersection,
    minimum_intersection: minimum,
  }
}
