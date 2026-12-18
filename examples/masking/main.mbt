// Runnable demonstration of the data cleaning and masking pipeline.
//
//     moon run examples/masking
//
// The report itself lives in the library package (demo_masking_report) so that a
// test can pin its content; this main only prints it.

///|
fn main {
  println(@datakit.demo_masking_report())
}
