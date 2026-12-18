// Masking helpers for sensitive fields.

///|
/// Build a run of `n` asterisks.
fn mask_run(n : Int32) -> String {
  let out : Array[Char] = []
  for _ in 0..<n {
    out.push('*')
  }
  String::from_array(out)
}

///|
/// Keep the first `head` and last `tail` characters, mask the middle.
fn keep_edges(s : String, head : Int32, tail : Int32) -> String {
  let chars = s.to_array()
  let n = chars.length()
  if n <= head + tail {
    return mask_run(n)
  }
  let out : Array[Char] = []
  for i in 0..<head {
    out.push(chars[i])
  }
  for _ in 0..<(n - head - tail) {
    out.push('*')
  }
  for i in (n - tail)..<n {
    out.push(chars[i])
  }
  String::from_array(out)
}

///|
/// Mask a phone number: keep the first 3 and last 4 digits.
pub fn mask_phone(s : String) -> String {
  let t = text_trim(s)
  let n = text_char_count(t)
  if n <= 7 {
    return mask_run(n)
  }
  keep_edges(t, 3, 4)
}

///|
/// Mask an ID card number: keep the first 6 and last 2 characters.
pub fn mask_id_card(s : String) -> String {
  let t = text_trim(s)
  let n = text_char_count(t)
  if n <= 8 {
    return mask_run(n)
  }
  keep_edges(t, 6, 2)
}

///|
/// Mask an email local part: keep the first character and the whole domain.
pub fn mask_email(s : String) -> String {
  let t = text_trim(s)
  match t.find("@") {
    None => mask_run(text_char_count(t))
    Some(at) => {
      let chars = t.to_array()
      let n = chars.length()
      if at <= 0 {
        return "***" + t
      }
      let out : Array[Char] = []
      out.push(chars[0])
      for _ in 1..<at {
        out.push('*')
      }
      for i in at..<n {
        out.push(chars[i])
      }
      String::from_array(out)
    }
  }
}

///|
/// Mask a person name: keep the surname, mask given names.
pub fn mask_name(s : String) -> String {
  let t = text_trim(s)
  let chars = t.to_array()
  if chars.length() <= 1 {
    return mask_run(chars.length())
  }
  let out : Array[Char] = []
  out.push(chars[0])
  for _ in 1..<chars.length() {
    out.push('*')
  }
  String::from_array(out)
}

///|
/// Mask a bank card number: keep the last 4 digits, mask the rest.
pub fn mask_bank_card(s : String) -> String {
  let t = text_trim(s)
  let n = text_char_count(t)
  if n <= 4 {
    return mask_run(n)
  }
  keep_edges(t, 0, 4)
}

///|
/// Mask an IPv4 address: keep the first two octets, mask the last two.
pub fn mask_ipv4(s : String) -> String {
  let t = text_trim(s)
  let parts = text_split(t, '.')
  if parts.length() != 4 {
    return mask_run(text_char_count(t))
  }
  parts[0] + "." + parts[1] + ".*.*"
}

///|
/// Mask a passport number: keep the first two characters and the last one.
pub fn mask_passport(s : String) -> String {
  let t = text_trim(s)
  let n = text_char_count(t)
  if n <= 3 {
    return mask_run(n)
  }
  keep_edges(t, 2, 1)
}

///|
/// Mask a license plate: keep the province character and the city letter.
pub fn mask_license_plate(s : String) -> String {
  let t = text_trim(s)
  let n = text_char_count(t)
  if n <= 2 {
    return mask_run(n)
  }
  keep_edges(t, 2, 0)
}

///|
/// Mask a street address: keep the leading administrative part, mask the rest.
pub fn mask_address(s : String) -> String {
  let t = text_trim(s)
  let n = text_char_count(t)
  if n <= 6 {
    return mask_run(n)
  }
  keep_edges(t, 6, 0)
}

///|
/// Apply a masking function to every value in one column.
pub fn mask_column(
  table : CsvTable,
  column_name : String,
  masker : (String) -> String,
) -> CsvTable {
  let header = table.headers()
  match header.search(column_name) {
    None => table
    Some(j) => {
      let new_rows : Array[Array[String]] = []
      for row in table.rows() {
        let copy : Array[String] = []
        for i in 0..<row.length() {
          if i == j {
            copy.push(masker(row[i]))
          } else {
            copy.push(row[i])
          }
        }
        new_rows.push(copy)
      }
      { headers: header, rows: new_rows, }
    }
  }
}
