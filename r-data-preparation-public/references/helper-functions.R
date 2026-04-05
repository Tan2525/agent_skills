# ==============================================================================
# Reusable Helper Functions for Data Preparation
# ==============================================================================
#
# Include these at the top of a data preparation script when the project has
# 10+ variables that share the same recoding pattern. They eliminate repetitive
# case_when() blocks.
#
# Usage: Copy the functions you need into the top of your script, below the
# library() calls but before the data preparation begins.
# ==============================================================================

# ------------------------------------------------------------------------------
# recode_ordinal
# ------------------------------------------------------------------------------
# Map ordered text labels to numeric codes in a single call.
#
# Arguments:
#   x       - The variable to recode
#   levels  - Character vector of ordered labels (low to high)
#   codes   - Numeric vector of codes (default: 1, 2, 3, ...)
#   na_vals - Values to treat as NA before recoding
#
# Returns: numeric vector
#
# Example:
#   recode_ordinal(
#     x      = Job_Satisfaction.Ori,
#     levels = c("Very dissatisfied", "Dissatisfied", "Neutral",
#                "Satisfied", "Very satisfied"),
#     codes  = 1:5,
#     na_vals = c("Don't Know", "Prefer not to say")
#   )
# ------------------------------------------------------------------------------
recode_ordinal <- function(x, levels, codes = seq_along(levels), na_vals = NULL) {
  if (!is.null(na_vals)) {
    x[x %in% na_vals] <- NA
  }
  mapping <- setNames(object = codes, nm = levels)
  result <- unname(mapping[as.character(x)])
  return(result)
}

# ------------------------------------------------------------------------------
# recode_factor
# ------------------------------------------------------------------------------
# Create an ordered factor from a variable in a single call.
#
# Arguments:
#   x       - The variable to convert
#   levels  - Character vector defining factor level order
#   labels  - Optional display labels (if different from levels)
#   na_vals - Values to treat as NA before factoring
#
# Returns: factor
#
# Example:
#   recode_factor(
#     x      = Worklifebalanceisimportant,
#     levels = c("Strongly disagree", "Disagree", "Uncertain", "Agree", "Strongly agree"),
#     na_vals = NULL
#   )
# ------------------------------------------------------------------------------
recode_factor <- function(x, levels, labels = NULL, na_vals = NULL) {
  if (!is.null(na_vals)) {
    x[x %in% na_vals] <- NA
  }
  if (!is.null(labels)) {
    return(factor(x = x, levels = levels, labels = labels))
  }
  return(factor(x = x, levels = levels))
}

# ------------------------------------------------------------------------------
# recode_reverse
# ------------------------------------------------------------------------------
# Reverse-code a numeric variable (e.g., for negatively worded items).
#
# Arguments:
#   x       - Numeric variable to reverse
#   max_val - The maximum value on the scale
#
# Formula: (max_val + 1) - x
#
# Example:
#   recode_reverse(x = Satisfaction_Local_Transit.Num, max_val = 4)
#   # 1->4, 2->3, 3->2, 4->1
# ------------------------------------------------------------------------------
recode_reverse <- function(x, max_val) {
  return((max_val + 1) - x)
}

# ------------------------------------------------------------------------------
# recode_numeric_missing
# ------------------------------------------------------------------------------
# Convert a column to numeric while treating specified strings as NA.
# Useful for columns read as character that contain "unknown", "missing", etc.
#
# Arguments:
#   x          - The variable to convert
#   na_strings - Character values to treat as NA (default: "missing", "unknown", "")
#
# Returns: numeric vector
#
# Example:
#   recode_numeric_missing(x = q28, na_strings = c("unknown", ""))
# ------------------------------------------------------------------------------
recode_numeric_missing <- function(x, na_strings = c("missing", "unknown", "")) {
  x[trimws(x) %in% na_strings] <- NA
  return(as.numeric(x))
}

# ------------------------------------------------------------------------------
# recode_spss_factor_to_numeric
# ------------------------------------------------------------------------------
# Extract numeric values from SPSS factor variables where the factor levels
# are numeric strings (e.g., "0", "1", "2", ...).
#
# Arguments:
#   x - A factor variable from foreign::read.spss()
#
# Returns: numeric vector
#
# Example:
#   recode_spss_factor_to_numeric(Brand_Perception_Premium__pre.Ori)
# ------------------------------------------------------------------------------
recode_spss_factor_to_numeric <- function(x) {
  return(as.numeric(levels(x))[x])
}
