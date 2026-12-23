.LogHeading <- function() {
  # the heading of a log's file lists, as a pattern: "Files in this change
  # set" (rProject 0.0.125), and "Files to update in Overleaf", which older
  # logs have and Send() and Verify() still read
  "(Files in this change set|Files to update in Overleaf)"
}
