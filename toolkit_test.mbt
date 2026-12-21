// Tests for the data toolkit modules — all imports fully qualified.

///|
test "csv parse simple" {
  let table = @moonbit-hackathon.parse_csv("name,age\nAlice,30\nBob,25")
  assert_eq(table.headers().length(), 2)
  assert_eq(table.row_count(), 2)
  assert_eq(table.column_count(), 2)
  assert_eq(table.get(0, 0), Some("Alice"))
  assert_eq(table.get(1, 1), Some("25"))
  assert_eq(table.get(2, 0), None)
}

///|
test "csv quoted field with comma and escaped quotes" {
  let table = @moonbit-hackathon.parse_csv(
    "id,note\n1,\"hello, world\"\n2,\"say \"\"hi\"\"\"",
  )
  assert_eq(table.get(0, 1), Some("hello, world"))
  assert_eq(table.get(1, 1), Some("say \"hi\""))
}

///|
test "csv quoted empty single-column record round trips" {
  let table = @moonbit-hackathon.parse_csv("value\n\"\"")
  assert_eq(table.row_count(), 1)
  assert_eq(table.get(0, 0), Some(""))
  let encoded = @moonbit-hackathon.serialize_csv(table)
  assert_eq(encoded, "value\r\n\"\"")
  let decoded = @moonbit-hackathon.parse_csv(encoded)
  assert_eq(decoded.row_count(), 1)
  assert_eq(decoded.get(0, 0), Some(""))
}

///|
test "csv empty and incomplete final records keep their boundaries" {
  let trailing_empty = @moonbit-hackathon.parse_csv("a,b\nx,")
  assert_eq(trailing_empty.row_count(), 1)
  assert_eq(trailing_empty.get(0, 0), Some("x"))
  assert_eq(trailing_empty.get(0, 1), Some(""))

  let blank_record = @moonbit-hackathon.parse_csv("value\n\n")
  assert_eq(blank_record.row_count(), 1)
  assert_eq(blank_record.get(0, 0), Some(""))

  assert_eq(@moonbit-hackathon.parse_csv("value\n").row_count(), 0)
  assert_eq(@moonbit-hackathon.parse_csv("value\n\"").row_count(), 0)
  assert_eq(@moonbit-hackathon.parse_csv("a,b\nx,\"").row_count(), 0)
  assert_eq(@moonbit-hackathon.parse_csv("a,b\nx,\"unfinished").row_count(), 0)
}

///|
test "csv quoted field with embedded LF newline" {
  let table = @moonbit-hackathon.parse_csv("id,note\n1,\"hello\nworld\"\n2,ok")
  assert_eq(table.row_count(), 2)
  assert_eq(table.get(0, 1), Some("hello\nworld"))
  assert_eq(table.get(1, 1), Some("ok"))
}

///|
test "csv quoted field with embedded CRLF newline" {
  let table = @moonbit-hackathon.parse_csv(
    "id,note\r\n1,\"a\r\nb\"\r\n2,ok\r\n",
  )
  assert_eq(table.get(0, 1), Some("a\r\nb"))
  assert_eq(table.row_count(), 2)
}

///|
test "csv round trip with embedded newline" {
  let table = @moonbit-hackathon.parse_csv("id,note\n1,\"x\ny\"")
  let text = @moonbit-hackathon.serialize_csv(table)
  let again = @moonbit-hackathon.parse_csv(text)
  assert_eq(again.get(0, 1), Some("x\ny"))
}

///|
test "csv CRLF line endings" {
  let table = @moonbit-hackathon.parse_csv("a,b\r\n1,2\r\n")
  assert_eq(table.row_count(), 1)
  assert_eq(table.get(0, 0), Some("1"))
  assert_eq(table.get(0, 1), Some("2"))
}

///|
test "csv doubled quotes inside multi-line quoted field" {
  let table = @moonbit-hackathon.parse_csv("a\n\"line1\nsay \"\"hi\"\"\"\nb")
  assert_eq(table.get(0, 0), Some("line1\nsay \"hi\""))
  assert_eq(table.row_count(), 2)
}

///|
test "csv round trip" {
  let table = @moonbit-hackathon.parse_csv("a,b\nx,1\ny,2")
  let text = @moonbit-hackathon.serialize_csv(table)
  let again = @moonbit-hackathon.parse_csv(text)
  assert_eq(again.get(0, 0), Some("x"))
  assert_eq(again.get(1, 1), Some("2"))
}

///|
test "csv serialize quotes special characters" {
  let table = @moonbit-hackathon.parse_csv("a,b\n\"x,y\",z")
  let text = @moonbit-hackathon.serialize_csv(table)
  assert_true(text.contains("\"x,y\""))
}

///|
test "text trim and normalize" {
  assert_eq(@moonbit-hackathon.text_trim("  hello  "), "hello")
  assert_eq(@moonbit-hackathon.text_normalize_space("a   b\t c"), "a b c")
  assert_true(@moonbit-hackathon.text_is_blank(" \t\r\n"))
  for
    blank in [
      "\u{000B}", "\u{000C}", "\u{0085}", "\u{00A0}", "\u{1680}", "\u{2000}", "\u{2001}",
      "\u{2002}", "\u{2003}", "\u{2004}", "\u{2005}", "\u{2006}", "\u{2007}", "\u{2008}",
      "\u{2009}", "\u{200A}", "\u{2028}", "\u{2029}", "\u{202F}", "\u{205F}", "\u{3000}",
    ] {
    assert_true(@moonbit-hackathon.text_is_blank(blank))
  }
  assert_false(@moonbit-hackathon.text_is_blank("x\u{00A0}"))
  assert_eq(@moonbit-hackathon.text_char_count("MoonBit"), 7)
}

///|
test "text split variants" {
  let a = @moonbit-hackathon.text_split("a,b,c", ',')
  assert_eq(a.length(), 3)
  assert_eq(a[2], "c")
  let b = @moonbit-hackathon.text_split_any("a,b;c", [',', ';'])
  assert_eq(b.length(), 3)
  assert_eq(b[1], "b")
  let lines = @moonbit-hackathon.text_split_lines("one\ntwo\n")
  assert_eq(lines.length(), 2)
}

///|
test "schema validate required and integer" {
  let cols = [
    @moonbit-hackathon.Column::new("name", @moonbit-hackathon.col_required()),
    @moonbit-hackathon.Column::new("age", @moonbit-hackathon.col_integer()),
  ]
  let schema = @moonbit-hackathon.Schema::new(cols)
  let good = @moonbit-hackathon.parse_csv("name,age\nAlice,30\nBob,25")
  assert_true(schema.is_valid(good))
  let bad = @moonbit-hackathon.parse_csv("name,age\n,30\nBob,abc")
  assert_eq(schema.error_count(bad), 2)
}

///|
test "schema reports missing column" {
  let schema = @moonbit-hackathon.Schema::new([
    @moonbit-hackathon.Column::new("email", @moonbit-hackathon.col_required()),
  ])
  let table = @moonbit-hackathon.parse_csv("name\nAlice")
  let errs = schema.validate(table)
  assert_eq(errs.length(), 1)
  assert_eq(errs[0].column(), "email")
}

///|
test "integer text detection" {
  assert_true(@moonbit-hackathon.is_integer_text("123"))
  assert_true(@moonbit-hackathon.is_integer_text("-42"))
  assert_false(@moonbit-hackathon.is_integer_text("12a"))
  assert_false(@moonbit-hackathon.is_integer_text(""))
}

///|
test "mask phone and id card" {
  assert_eq(@moonbit-hackathon.mask_phone("13812345678"), "138****5678")
  assert_eq(
    @moonbit-hackathon.mask_id_card("123456199001011234"),
    "123456**********34",
  )
  assert_eq(@moonbit-hackathon.mask_name("郭隆隆"), "郭**")
}

///|
test "mask email" {
  assert_eq(@moonbit-hackathon.mask_email("abc123@qq.com"), "a*****@qq.com")
}

///|
test "mask a whole column" {
  let table = @moonbit-hackathon.parse_csv("name,phone\nAlice,13812345678")
  let masked = @moonbit-hackathon.mask_column(
    table, "phone", @moonbit-hackathon.mask_phone,
  )
  assert_eq(masked.get(0, 1), Some("138****5678"))
}

///|
test "stats mean median and friends" {
  let v = [1.0, 2.0, 3.0, 4.0]
  assert_eq(@moonbit-hackathon.stats_mean(v), Some(2.5))
  assert_eq(@moonbit-hackathon.stats_median(v), Some(2.5))
  assert_eq(@moonbit-hackathon.stats_min(v), Some(1.0))
  assert_eq(@moonbit-hackathon.stats_max(v), Some(4.0))
  assert_eq(@moonbit-hackathon.stats_sum(v), 10.0)
  assert_eq(@moonbit-hackathon.stats_quantile(v, 0.0), Some(1.0))
  assert_eq(@moonbit-hackathon.stats_quantile(v, 1.0), Some(4.0))
}

///|
test "stats median odd and std dev" {
  let v = [3.0, 1.0, 2.0]
  assert_eq(@moonbit-hackathon.stats_median(v), Some(2.0))
  match
    @moonbit-hackathon.stats_std_dev([2.0, 4.0, 4.0, 4.0, 5.0, 5.0, 7.0, 9.0]) {
    Some(s) => assert_true(s > 1.99 && s < 2.01)
    None => assert_false(true)
  }
}

///|
test "stats empty input" {
  let empty : Array[Double] = []
  assert_eq(@moonbit-hackathon.stats_mean(empty), None)
  assert_eq(@moonbit-hackathon.stats_median(empty), None)
}

///|
test "column to doubles pipeline" {
  let table = @moonbit-hackathon.parse_csv("x\nabc\n-2.5\n10\nnot-a-number")
  let nums = @moonbit-hackathon.column_to_doubles(table, "x")
  assert_eq(nums.length(), 2)
  assert_eq(@moonbit-hackathon.stats_sum(nums), 7.5)
}

///|
test "schema reports ragged rows with row numbers" {
  let cols = [
    @moonbit-hackathon.Column::new("name", @moonbit-hackathon.col_required()),
    @moonbit-hackathon.Column::new("age", @moonbit-hackathon.col_integer()),
  ]
  let schema = @moonbit-hackathon.Schema::new(cols)
  // Header declares 2 columns; row 2 has an extra cell, row 3 is short.
  let table = @moonbit-hackathon.parse_csv(
    "name,age\nAlice,30\nBob,25,extra\nCara",
  )
  let errs = schema.validate(table)
  // Ragged rows come first. Line numbers count the header as line 1,
  // so data row 2 is line 3 and data row 3 is line 4.
  assert_eq(errs[0].row(), 3)
  assert_eq(errs[0].column(), "")
  assert_eq(errs[1].row(), 4)
  assert_eq(errs[1].column(), "")
  // The short row also trips the integer check on the now-empty "age" cell.
  assert_true(errs.length() >= 2)
  assert_eq(schema.is_valid(table), false)
}

///|
test "schema accepts rows matching header width" {
  let cols = [
    @moonbit-hackathon.Column::new("name", @moonbit-hackathon.col_required()),
  ]
  let schema = @moonbit-hackathon.Schema::new(cols)
  let table = @moonbit-hackathon.parse_csv("name,note\nAlice,ok\nBob,fine")
  assert_eq(schema.validate(table).length(), 0)
  assert_true(schema.is_valid(table))
}

///|
test "schema error line numbers count the header as line 1" {
  let cols = [
    @moonbit-hackathon.Column::new("name", @moonbit-hackathon.col_required()),
  ]
  let schema = @moonbit-hackathon.Schema::new(cols)
  // Line 1 is the header; the blank name is on line 3 of the source.
  let table = @moonbit-hackathon.parse_csv("name\nAlice\n\nBob")
  let errs = schema.validate(table)
  assert_eq(errs.length(), 1)
  assert_eq(errs[0].row(), 3)
  assert_eq(errs[0].column(), "name")
  // Header-level problems report row 0.
  let missing = schema.validate(@moonbit-hackathon.parse_csv("other\nx"))
  assert_eq(missing[0].row(), 0)
}

///|
test "schema row indices count CSV records, not physical lines in quoted fields" {
  let schema = @moonbit-hackathon.Schema::new([
    @moonbit-hackathon.Column::new("name", @moonbit-hackathon.col_required()),
  ])
  let table = @moonbit-hackathon.parse_csv(
    "name,note\n\"Ada\nLovelace\",ok\n,blank",
  )
  let errors = schema.validate(table)
  assert_eq(errors.length(), 1)
  assert_eq(errors[0].row(), 3)
}
