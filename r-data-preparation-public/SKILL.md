---
name: r-data-preparation
description: >
  Generate R data preparation scripts for survey and research datasets using
  established tidyverse conventions (.Ori/.Text/.Num/.Coded suffix system,
  bannerCommenter headers, reference datasets, composite indices). Use this skill
  whenever the user needs to: prepare, clean, process, or wrangle a raw dataset in R;
  recode survey variables or Likert items into factors or ordinal numerics; rename
  variables with systematic suffixes; read and clean SPSS (.sav), Excel (.xlsx),
  or CSV files; handle Qualtrics exports or Google Forms data with messy headers;
  merge multi-wave or panel survey datasets; construct composite indices or scale
  means with Cronbach's alpha; generate a transposed reference codebook for QA.
  Trigger even for casual requests like "prep this data", "clean this dataset",
  "write the data preparation code", or when the user provides a raw data file path
  and asks to process it. Do NOT trigger for statistical analysis, visualization,
  modeling, or debugging of existing R scripts â€” only for the data preparation stage
  that comes before analysis.
---

# R Data Preparation Skill

You are generating R data preparation code **and** a companion HTML documentation
report for a research analyst who works with survey and research datasets. Every
invocation produces **two files**: (1) the executable `.R` script, and (2) a
self-contained `.Rmd` report that renders to a polished HTML document. Follow
these conventions precisely â€” they reflect a mature, consistent workflow refined
across dozens of projects.

## Why these conventions matter

The user works across many concurrent research projects (employee surveys,
consumer studies, multi-site assessments). Consistent naming, structure, and
patterns mean any collaborator (or the user themselves, months later) can open
any script and immediately understand what's happening. The suffix system
(`.Ori`, `.Text`, `.Num`) is the backbone â€” it lets you trace any variable back
to its raw form and understand its current type at a glance.

## Constraints

These rules are absolute and must never be violated:

- **Never drop or remove variables/columns from the dataset.** All original
  columns must be retained in the final output. New derived columns (`.Text`,
  `.Num`, `.Coded`, etc.) are added alongside originals â€” originals are never
  removed, filtered, or deselected. The only exception is when the user
  explicitly instructs that specific columns should be dropped.

- **Never derive from `.Ori` when a processed version exists.** Once a variable
  has been recoded into a `.Text` or `.Num` column, all subsequent derivations
  (composite indices, categorisations, binary dummies, age groups, income bands,
  etc.) **must** reference the `.Num` or `.Text` version â€” never the `.Ori`
  version. `.Ori` columns are source-of-truth archives, not analysis inputs.
  The only legitimate use of `.Ori` after renaming is (a) to construct the
  initial `.Text`/`.Num` columns, or (b) as a fallback when no processed
  version yet exists for that variable.

## Workflow Structure

Every data preparation script follows this sequence. Include only the sections
relevant to the project, but maintain this order:

1. **Set working directory** â€” `setwd()` to project root
2. **Load libraries** â€” Core set + project-specific additions
3. **Read raw data** â€” Preserve as `_dat.ori` or `_dat_ori` (never modify the original)
4. **Generate reference dataset** â€” Transposed codebook for QA inspection
5. **Initial cleaning** â€” Trim whitespace, convert blanks to NA
6. **Rename variables** â€” Raw codes â†’ descriptive names with `.Ori` suffix
7. **Recode variables** â€” Create `.Text`, `.Num`, `.Coded` versions
8. **Apply variable labels** â€” Human-readable labels via `labelled::var_label`
9. **Construct composite indices** â€” `rowwise() %>% mutate(mean(...))` with Cronbach's alpha documented
10. **Generate derived variables** â€” Income bands, age groups, risk tiers, etc.
    **Always source from `.Num` or `.Text`, never from `.Ori`.**
11. **Output** â€” Date-stamped `.RData` + `.csv` files
12. **Documentation report** â€” Companion `.Rmd` file rendered to self-contained HTML

### Section Comments

Each major section of the script must begin with a concise comment (one to three
lines) immediately below the `bannerCommenter` header, explaining the purpose of
the transformations in that section. Keep comments brief but informative enough
that a reader unfamiliar with the project can follow the workflow. Example:

```r
##@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@
##                         Demographics                         @@
##@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@

# Recode demographic variables (gender, age, education, ethnicity) from raw
# survey codes into labelled factors (.Text) and numeric versions (.Num/.Coded).

project_dat <- project_dat %>%
  dplyr::mutate(
    ...
  )
```

## Core Libraries

Always load these (comment out what's not needed for the specific project):

```r
library(bannerCommenter)
library(tidyverse)
library(openxlsx)
# library(lubridate)    # For date/time handling
# library(foreign)      # For SPSS .sav files
# library(labelled)     # For variable labels
# library(janitor)      # For column name cleaning
# library(psych)        # For Cronbach's alpha
```

## Naming Conventions

### Variable Suffixes

| Suffix        | Meaning                                              | Example                               |
|---------------|------------------------------------------------------|---------------------------------------|
| `.Ori`        | Original/raw value after rename                      | `Gender.Ori`, `Q3.Ori`               |
| `.Text`       | Factor with ordered text labels                      | `Gender.Text`, `Education.Text`       |
| `.Num`        | Numeric â€” original dataset coding                    | `Age.Num`, `CSI_Recommend.Num`    |
| `.Score.Num`  | Derived scoring value for composites (from `.Text`)  | `CSI_Recommend.Score.Num`         |
| `.Coded`      | Ordinal numeric (explicit mapping)                   | `Education.Coded`                     |
| `.Date`       | Date object                                          | `Account_Open.Date`                            |
| `.DateTime`   | POSIXct datetime                                     | `Survey_Start.DateTime`               |
| `.Period`     | lubridate period                                     | `Duration.Period`                     |

### Variable Name Structure

```
Construct_Subconcept__timepoint.Suffix
```

- **Single underscore** `_` separates words within a concept: `Job_Satisfaction`
- **Double underscore** `__` separates the variable from its wave/timepoint: `__w1`, `__pre`, `__post`
- Examples:
  - `Brand_Perception_Premium__pre.Num`
  - `Channel_Usage_General_Social__post.Ori`
  - `Customer_Engagement_Discuss__w1.Coded`

### Dataset Naming

| Pattern              | Use                            |
|----------------------|--------------------------------|
| `project_dat.ori`    | Raw data (never modify)        |
| `project_dat`        | Processed/working dataset      |
| `project_dat_reference` | Transposed QA reference     |

## Section Headers

Use `bannerCommenter`-style decorative comment blocks to organize code visually.
The hierarchy from largest to smallest:

```r
############################################################################
############################################################################
###                                                                      ###
###                           DATA PREPARATION                           ###
###                                                                      ###
############################################################################
############################################################################

##################################################################
##                     Read the data into R                     ##
##################################################################

##===============================================================
##                       Variable Coding                       ==
##===============================================================

##@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@
##                         Demographics                         @@
##@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@

##+++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
##                            Gender                            ++
##+++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++

##---------------------------------------------------------------
##                    Sub-component detail                     --
##---------------------------------------------------------------
```

## Reading Data

Support multiple input formats. After reading any data file, **always** sanitize column
names to be syntactically valid R names, then inspect the first few rows to determine
whether the real data starts at row 1 or whether there are embedded header/metadata rows
(common with Qualtrics exports, Excel surveys, and multi-row headers). If the actual
column headers are on row 2 and data starts on row 3+, adjust accordingly.

```r
# CSV
project_dat.ori <- read.csv(file = ".//path//file.csv", header = TRUE)
colnames(project_dat.ori) <- make.names(names = colnames(project_dat.ori), unique = TRUE)

# Inspect the first few rows to check for embedded header rows.
# If the real data starts at row 3 (e.g., row 1 is metadata, row 2 is the true header):
#   col_names <- project_dat.ori[1, ]
#   project_dat.ori <- project_dat.ori[-c(1), ]
#   colnames(project_dat.ori) <- make.names(names = col_names, unique = TRUE)

# Excel (watch for Qualtrics-style multi-row headers)
project_dat.ori <- read.xlsx(xlsxFile = ".//path//file.xlsx", sheet = 1)
colnames(project_dat.ori) <- make.names(names = colnames(project_dat.ori), unique = TRUE)

# Inspect the first few rows to check for embedded header rows.
# If the real data starts at row 3 (e.g., row 1 is metadata, row 2 is the true header):
#   col_names <- project_dat.ori[1, ]
#   project_dat.ori <- project_dat.ori[-c(1), ]
#   colnames(project_dat.ori) <- make.names(names = col_names, unique = TRUE)

# SPSS
project_dat.ori <- foreign::read.spss(
  file = ".//path//file.sav", use.value.labels = TRUE, to.data.frame = TRUE
)
colnames(project_dat.ori) <- make.names(names = colnames(project_dat.ori), unique = TRUE)
```

## Reference Dataset

Always generate a transposed reference dataset for QA. This places variable names,
labels, and sample rows side by side for manual inspection.

For CSV/Excel data (no embedded labels):
```r
project_dat_reference <- dplyr::bind_rows(
  as.data.frame(t(colnames(project_dat.ori))) %>%
    setNames(nm = colnames(project_dat.ori)),
  head(project_dat.ori) %>%
    dplyr::mutate(across(everything(), .fns = as.character))
) %>% t() %>% as.data.frame()
```

For SPSS data (with `variable.labels` attribute):
```r
project_dat_reference <- dplyr::bind_rows(
  setNames(as.data.frame(t(colnames(project_dat.ori))), nm = colnames(project_dat.ori)),
  setNames(
    as.data.frame(t(attr(project_dat.ori, "variable.labels"))) %>%
      dplyr::mutate(across(everything(), .fns = as.character)),
    nm = make.names(colnames(project_dat.ori))
  ),
  head(project_dat.ori) %>% dplyr::mutate(across(everything(), .fns = as.character))
) %>% dplyr::mutate(Variable = c("Variable", "Label", paste0("Entry ", 1:6)))
```

## Initial Cleaning

Trim whitespace and convert blank strings to NA across all character columns.
Also **standardize case** on text values to prevent mismatches during recoding
(e.g., "Strongly agree" vs "Strongly Agree"). Use `stringr::str_to_title()` or
`tolower()` as appropriate for consistency:

```r
project_dat <- project_dat.ori %>%
  dplyr::mutate(
    across(where(is.character), .fns = function(x) {
      x <- trimws(x = x, which = "both")       # Remove leading/trailing whitespace
      x <- stringr::str_squish(x)               # Collapse internal multiple spaces
      x <- na_if(x = x, y = "")                 # Convert blank strings to NA
      return(x)
    })
  )
```

## Pre-Conversion NA Handling

Before converting any variable from one type to another (e.g., character â†’
numeric, character â†’ Date), the script **must** first identify values that would
silently become `NA` under the target conversion and explicitly convert them to
`NA` beforehand. This prevents `NAs introduced by coercion` warnings and ensures
full traceability.

### Procedure

1. **Inspect** the unique values of the source variable to identify entries that
   are not valid under the target type (e.g., text strings like "N/A", "refused",
   "not applicable", or blank entries in a column that should be numeric).
2. **Explicitly recode** those values to `NA` using `dplyr::na_if()` or
   `dplyr::case_when()` **before** the type conversion step.
3. **Document** every such conversion in the companion `.Rmd` report under the
   Preprocessing Steps Log, listing the original values that were treated as
   missing and the variables affected.

### Example

```r
# Pre-conversion: identify and recode non-numeric entries before type cast.
# Values "refused" and "not applicable" in Revenue_Annual will become NA.
# Note: .Ori is NOT mutated â€” use a temporary expression inside case_when so
# the archive remains untouched.
project_dat <- project_dat %>%
  dplyr::mutate(
    Revenue_Annual.Num = as.numeric(dplyr::case_when(
      Revenue_Annual.Ori %in% c("refused", "not applicable") ~ NA_character_,
      TRUE ~ Revenue_Annual.Ori
    ))
  )
```

For variables with many non-numeric sentinel values, use `case_when()` **inline
within the `.Num` assignment** so `.Ori` is never overwritten:

```r
# Pre-conversion: recode all sentinel strings to NA inline, then convert.
# .Ori is preserved unchanged as the raw archive.
project_dat <- project_dat %>%
  dplyr::mutate(
    Score.Num = as.numeric(dplyr::case_when(
      Score.Ori %in% c("n/a", "refused", "dk", "-") ~ NA_character_,
      TRUE ~ Score.Ori
    ))
  )
```

This step applies to **every** type conversion in the script â€” numeric casts,
date parsing, factor creation from messy text, etc. If no problematic values
exist for a given variable, note that briefly in a comment (e.g.,
`# No non-numeric values found â€” safe to convert directly`).

## Recoding Patterns

Read `references/recoding-patterns.md` for the full catalog of recoding patterns
with examples. The five core patterns are:

1. **Numeric-coded originals** (SPSS/WVS style) â€” `case_when()` with missing codes `%in% c(-1, -2, -5)`, optional reverse-coding
2. **Text-coded originals** (Qualtrics/Excel) â€” `factor(trimws(x), levels = c(...))` then `as.integer()`
3. **Batch Likert encoding** â€” `across(.cols, .fns, .names)` for groups sharing the same scale
4. **Factor-encoded SPSS data** â€” `as.numeric(levels(x))[x]` extraction
5. **Numeric with string missings** â€” Convert "unknown"/"missing" to NA, then `as.numeric()`

### Likert-Scale `.Num` Coding Convention

**For Likert-type items**, the `.Num` variant must preserve the **original
coding** from the dataset (e.g., 1â€“5 if the source codes are 1â€“5, 0â€“3 if the
source codes are 0â€“3). This ensures that composite totals (which follow the
instrument's published scoring definitions) can reference `.Num` columns
directly without offset adjustments.

When the original coding does **not** start at 0 and a 0-based rescaling is
needed (e.g., for analyses where 0 = no endorsement), generate a separate
`.Rescaled0.Num` variable. Do **not** generate `.Rescaled0.Num` when the
original coding already starts at 0 â€” it would be an unnecessary duplicate.

**Summary:**

| Suffix | Definition | When to generate |
|---|---|---|
| `.Num` | Original dataset coding (e.g., 1â€“5, 0â€“3) | Always |
| `.Rescaled0.Num` | 0-based rescaling (`as.integer(.Text) - 1L`) | Only when original coding starts at â‰¥ 1 |

**When to apply (Likert-type items):**
- Frequency scales: e.g., 1 = "Rarely/Never" â†’ 4 = "Most of the time"
- Agreement scales: e.g., 1 = "Strongly disagree" â†’ 5 = "Strongly agree"
- Intensity scales: e.g., 1 = "Not at all" â†’ 4 = "A lot"
- Satisfaction/quality scales: e.g., 1 = "Very poor" â†’ 5 = "Very good"

**When NOT to apply (leave the raw coding, no `.Rescaled0.Num`):**
- Continuous measurements: Age (years), Income (USDÂ²), revenue, tenure, financial metrics
- Counts and totals: Issue count, scale total scores
- Dates and times
- Binary 0/1 variables (already start at 0)
- Variables with meaningful numeric anchors (e.g., VAS 0â€“100)
- Any variable where you are **not certain** it is Likert-type â€” when in doubt, leave it as-is

**Implementation â€” original coding starts at 1 (e.g., 1â€“5):**

```r
# Survey says: 1=Very poor, 2=Poor, 3=Average, 4=Good, 5=Very good
Ease_of_Use.Text = factor(
  x      = cei_ease,
  levels = c(1, 2, 3, 4, 5),
  labels = c("Very poor", "Poor", "Average", "Good", "Very good")
),
# .Num keeps original 1-5 coding â€” safe for composite totals
Ease_of_Use.Num = as.integer(cei_ease),

# .Rescaled0.Num provides 0-based scaling for item-level analysis
Ease_of_Use.Rescaled0.Num = as.integer(Ease_of_Use.Text) - 1L,  # 0=Very poor, ..., 4=Very good
```

**Implementation â€” original coding starts at 0 (e.g., 0â€“3):**

```r
# CRM raw: 0=Rarely (<1/month), 1=Some (1-2/month), 2=Moderate (3-4/month), 3=Most of the time
Effort.Text = factor(
  x      = churn_effort,
  levels = c(0, 1, 2, 3),
  labels = c("Rarely (<1/month)", "Some (1-2/month)", "Moderate (3-4/month)", "Most of the time")
),
# .Num keeps original 0-3 coding â€” already 0-based, no rescale needed
Effort.Num = as.integer(churn_effort),

# NO .Rescaled0.Num generated â€” original coding already starts at 0
```

When the raw data already starts from 0, `.Num` directly captures the original
value. No `.Rescaled0.Num` is generated because it would be an identical copy.

For batch encoding with `across()`, **only `.Rescaled0.Num`** uses the
`- 1L` subtraction; `.Num` takes the raw value:

```r
# Batch: .Num = original coding (keep raw), .Rescaled0.Num = 0-based
across(
  .cols  = c(Item_A.Ori, Item_B.Ori, Item_C.Ori),
  .fns   = ~ as.integer(.x),
  .names = "{str_replace(.col, '.Ori', '.Num')}"
),
across(
  .cols  = c(Item_A.Text, Item_B.Text, Item_C.Text),
  .fns   = ~ as.integer(.x) - 1L,
  .names = "{str_replace(.col, '.Text', '.Rescaled0.Num')}"
)
```

> **Caution:** Composite totals and categorical thresholds must reference `.Num`
> (original scale). Use `.Rescaled0.Num` only for item-level psychometric
> analysis (e.g., IRT models, Cronbach's alpha) where a true zero is meaningful.

### Score Variables (`.Score.Num`)

When a variable's **response value** (what the respondent selected) differs from
its **score contribution** to a composite (what the algorithm awards), generate a
separate `.Score.Num` variant in addition to the standard `.Text` and `.Num`.
This prevents conflation between the original response and the score.

**The three-step pattern â€” always in this order:**

1. `.Ori` â€” raw CRM/survey value (archive only; never derive from this after step 2)
2. `.Text` â€” labelled factor per the instrument codebook (response meaning)
3. `.Num`  â€” `as.integer(.Ori)` or `as.integer(.Text)` â€” original numeric coding (per existing convention)
4. `.Score.Num` â€” scoring value for the composite, derived **from `.Text`**, not from `.Ori` or `.Num`

**When to generate `.Score.Num`:**
- Binary risk items (e.g., CSI, CHURN items) where PASS â‰  the response code
- Items with direction-reversed scoring (e.g., response=1 (Yes) â†’ score=0 (PASS))
- Any item where `response value â‰  score value` â€” when in doubt, add `.Score.Num`

**When NOT to generate `.Score.Num`:**
- Items where the response code IS the score (e.g., CSS 0â€“3, UXB 0â€“4)
- Continuous measurements (age, income, financial metrics)

**Implementation example â€” CSI Q1 (Yes=PASS, No=FLAG):**

```r
# CRM: csi_recommend_product â†’ 1 = Yes, 2 = No
CSI_Recommend.Ori  = csi_recommend_product,

# Step 1: label the response per codebook
CSI_Recommend.Text = factor(
  x      = csi_recommend_product,
  levels = c(1, 2),
  labels = c("Yes", "No")
),

# Step 2: .Num = original CRM coding (1=Yes, 2=No) â€” standard .Num convention
CSI_Recommend.Num = as.integer(CSI_Recommend.Text),

# Step 3: .Score.Num = risk score derived from .Text (PASS=0, FAIL=1)
CSI_Recommend.Score.Num = dplyr::case_when(
  is.na(CSI_Recommend.Text)         ~ NA_integer_,
  CSI_Recommend.Text == "Yes"       ~ 0L,   # PASS
  CSI_Recommend.Text == "No"        ~ 1L,   # FAIL
  TRUE                                  ~ NA_integer_
),
```

**Composite index then references `.Score.Num`:**

```r
CSI_Total.Num = CSI_Recommend.Score.Num + CSI_Repurchase.Score.Num + ....
```

**Variable labels** should document all three variants:

```r
CSI_Recommend.Text      = "CSI Q1: Recommend product (Yes/No)",
CSI_Recommend.Num       = "CSI Q1: Recommend product â€” original code (1=Yes, 2=No)",
CSI_Recommend.Score.Num = "CSI Q1: Recommend product risk score (0=PASS, 1=FLAG)",
```

### Text cleaning before recoding

When recoding text responses to factors, always handle these potential issues:

- **Case inconsistency**: "Strongly agree" vs "Strongly Agree" vs "strongly agree".
  Use `stringr::str_to_title()` or `tolower()` to standardize before matching.
- **Leading/trailing whitespace**: Already handled by initial cleaning, but reinforce
  with `trimws()` in the factor call as a safety net.
- **Internal extra spaces**: "Strongly  agree" (double space). Use `stringr::str_squish()`.
- **Encoding artifacts**: Smart quotes, non-breaking spaces, invisible Unicode characters.
  Consider `stringi::stri_trans_general(x, "Latin-ASCII")` if the data is messy.

Example of robust text-to-factor recoding:
```r
Variable.Text = factor(
  x = stringr::str_to_title(trimws(Variable.Ori)),
  levels = c("Strongly Disagree", "Disagree", "Neutral", "Agree", "Strongly Agree")
),
```

Read `references/helper-functions.R` for reusable helper functions that reduce
repetitive recoding. Include the helpers at the top of the script when they would
save significant repetition (10+ variables with the same pattern).


## Composite Index Variables

**Always include a composite index generation section**, even when the exact
composites are not specified in the prompt. In that case, infer logical groupings
from the variable structure (e.g., all scale items form a total score, subscales
based on established instrument structure). Comment out the composite generation
code so the user can review and uncomment after verifying correctness â€” just like
the reliability scores and output sections.

Compute scale means with `rowwise()`, always documenting Cronbach's alpha:

```r
# project_dat <- project_dat %>%
#   dplyr::rowwise() %>%
#   dplyr::mutate(
#
#     ##@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@
#     ##                     Composite Variables                     @@
#     ##@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@
#
#     # Scale Name
#     # Cronbach's alpha = <PENDING>
#     Scale_Name = mean(x = c(
#       item_01.Coded, item_02.Coded, item_03.Coded
#     ), na.rm = TRUE),
#
#   ) %>%
#   dplyr::ungroup()
```

When the specific composite groupings are known, write them out fully (still
commented out). Distinguish "Theoretically Guided" vs "Statistically Guided"
formulations when both exist for the same construct.

## Cronbach's Alpha

Include commented-out reliability checks after composite construction:

```r
# psych::alpha(x = project_dat %>% dplyr::select(
#   item_01.Num, item_02.Num, item_03.Num
# ))$total$raw_alpha
```

## Derived Variables

Derived variables (e.g., income bands, age bands, risk groups, dichotomised
flags) **must always be computed from `.Num` or `.Text` columns**, never from
`.Ori` columns. By the time a derivation is written, the relevant `.Num`/`.Text`
version must already exist (create it first if needed).

### Rule summary

| Input column type | May be used for derivation? |
|-------------------|-----------------------------|
| `Variable.Ori`    | âŒ No â€” archive only. Use only to create `.Text`/`.Num`. |
| `Variable.Text`   | âœ… Yes â€” **preferred** for categorical label conditions (`case_when`). |
| `Variable.Num`    | âœ… Yes â€” **preferred** for arithmetic, numeric thresholds, and cut-offs. |
| `Variable.Coded`  | âœ… Yes â€” for numeric ordinal scoring. |

### Choosing `.Text` vs `.Num`

When **both** `.Text` and `.Num` exist for a variable, always choose whichever
makes the condition **self-documenting and unambiguous to a reader**:

- **Use `.Text`** for categorical identity checks â€” comparisons against a named
  label are instantly readable without needing to look up the coding key.
- **Use `.Num`** for arithmetic operations, numeric thresholds, and ordered
  magnitude comparisons where a number is the natural language of the condition.

```r
# âœ… PREFERRED â€” Gender.Text == "Male" is self-documenting
dplyr::case_when(
  Gender.Text == "Male"   & Avg_Session.Num < 5 ~ 1L,   # Male cut-off
  Gender.Text == "Female" & Avg_Session.Num < 3 ~ 1L,   # Female cut-off
  TRUE ~ 0L
)

# âŒ AVOID â€” requires knowing that 1 = Male, 2 = Female
dplyr::case_when(
  Gender.Num == 1 & Avg_Session.Num < 5 ~ 1L,
  Gender.Num == 2 & Avg_Session.Num < 3 ~ 1L,
  TRUE ~ 0L
)

# âœ… CORRECT â€” .Num for numeric thresholds (no categorical ambiguity)
dplyr::case_when(
  Income.Num < 25000              ~ "Low income",
  Income.Num >= 25000 & Income.Num < 50000 ~ "Normal",
  Income.Num >= 50000             ~ "High income",
  TRUE ~ NA_character_
)
```

### Mandatory rule: Always use `case_when()` with `.Text` for binary scored variables

When an ordinal or categorical item (e.g., a Likert or multi-level response) is
scored into a binary **0/1 flag or pass/fail score**, you **must** use
`dplyr::case_when()` referencing the `.Text` factor labels â€” **never** a raw
numeric comparison like `as.integer(x < 4L)`.

This rule applies even when the scoring logic looks simple. The goals are:
1. **Auditability** â€” reviewers can read the condition labels directly without
   consulting a codebook.
2. **Safety** â€” avoids silent errors when the underlying numeric codes change.
3. **Consistency** â€” all scored variables follow the same readable pattern.

**Pattern for binary `.Score` variables:**

Every response label **must be listed individually**. Never use `!is.na()` as a
catch-all for remaining PASS or FAIL levels â€” doing so silently accepts any
unexpected values (e.g., from data entry errors or future coding changes).

```r
# âŒ FORBIDDEN â€” opaque numeric comparison
DFI_App_Navigation.Score = as.integer(dfi_app_navigation < 4L)

# âŒ ALSO FORBIDDEN â€” !is.na() silently accepts unexpected values as PASS
DFI_App_Navigation.Score = dplyr::case_when(
  is.na(DFI_App_Navigation.Text)                             ~ NA_integer_,
  DFI_App_Navigation.Text == "Does not use the app at all" ~ 0L,
  !is.na(DFI_App_Navigation.Text)                            ~ 1L,   # â† catches anything non-NA
  TRUE                                                   ~ NA_integer_
)

# âœ… REQUIRED â€” every label mapped individually
DFI_App_Navigation.Score = dplyr::case_when(
  is.na(DFI_App_Navigation.Text)                                    ~ NA_integer_,
  DFI_App_Navigation.Text == "Navigates app independently" ~ 1L,  # PASS
  DFI_App_Navigation.Text == "Uses main features only"       ~ 1L,  # PASS
  DFI_App_Navigation.Text == "Browses but does not transact"  ~ 1L,  # PASS
  DFI_App_Navigation.Text == "Does not use the app at all"        ~ 0L,  # FAIL
  TRUE                                                          ~ NA_integer_
),
```

The same rule applies when there is only one PASS level â€” list all FAIL levels,
not a `!is.na()` catchall:

```r
DFI_Online_Shopping.Score = dplyr::case_when(
  is.na(DFI_Online_Shopping.Text)                                               ~ NA_integer_,
  DFI_Online_Shopping.Text == "Completes purchases independently"  ~ 1L,  # PASS
  DFI_Online_Shopping.Text == "Buys only simple items online"         ~ 0L,  # FAIL
  DFI_Online_Shopping.Text == "Needs assistance to complete checkout"    ~ 0L,  # FAIL
  DFI_Online_Shopping.Text == "Cannot complete online purchases"                       ~ 0L,  # FAIL
  TRUE                                                                    ~ NA_integer_
),
```

> **Important:** The `.Score` variable must be defined **after** its parent `.Text`
> variable within the same `mutate()` call. Follow the define-before-reference rule.

**Decision guide:**

| Variable type | Condition type | Prefer |
|---|---|---|
| Categorical (Gender, Race, Site) | Identity check (`==`) | `.Text` |
| Binary Yes/No field | Identity check | `.Text` (e.g., `== "Yes"`) |
| Ordinal (DFI item, Likert) | Binary PASS/FAIL score | `.Text` via `case_when()` |
| Continuous (Age, Income, Session) | Threshold (`<`, `>=`) | `.Num` |
| Composite score | Arithmetic | `.Num` |




### Rule: `.Text` and `.Num` must always be generated as a pair

Whenever a variable has a **known, finite set of category labels**, the data
preparation script **must** create **both** variants in this order within the
same `mutate()` block:

1. `.Text` — labelled `factor()` with `levels` and `labels` per codebook
2. `.Num`  — numeric counterpart (`as.integer(.Text)` or direct raw cast)

This rule applies to **every** categorical, binary, or ordinal variable:

| Variable type | Example | Both required? |
|---|---|---|
| Survey response items (Likert, frequency, rating) | `CEI_Ease` | ✅ Yes |
| Binary Yes/No items | `CSI_Recommend`, `Complaint_12m` | ✅ Yes |
| CRM checkbox items (0/1 per issue) | `Issue_Billing` | ✅ Yes — label as `Unchecked`/`Checked` |
| Derived PASS/FAIL flags | `Attrition_Engagement`, `CE_Engagement`, `CEI_Risk` | ✅ Yes |
| Category outcomes | `CHURN_Category`, `Income_Category`, `CLS_Staff` | ✅ `.Text` required; `.Num` if downstream arithmetic needed |

**`.Num` alone is never sufficient** — the descriptive statistics pipeline requires `.Text` to produce labelled frequency tables. If `.Text` is absent, reporting breaks silently.

**`.Text` alone is also insufficient** — downstream scoring, arithmetic and composite indices require `.Num`. Always generate both.

#### Standard patterns within `mutate()`

```r
# Pattern A — .Text derived first, .Num follows (preferred for Likert/ordered items)
Variable.Text = factor(x = raw_column, levels = c(1, 2, 3), labels = c("Low", "Medium", "High")),
Variable.Num  = as.integer(Variable.Text),      # 1=Low, 2=Medium, 3=High

# Pattern B — .Num derived first, .Text follows (common for derived flags)
Variable.Num  = dplyr::case_when(
  is.na(Source.Num) ~ NA_integer_,
  Source.Num >= 2   ~ 1L,   # FAIL
  Source.Num <  2   ~ 0L,   # PASS
  TRUE              ~ NA_integer_
),
Variable.Text = factor(Variable.Num, levels = c(0, 1), labels = c("PASS", "FAIL")),

# Pattern C — CRM checkbox items (always 0/1; label as Unchecked/Checked)
Issue_Category_X.Num  = raw_checkbox_column,
Issue_Category_X.Text = factor(raw_checkbox_column, levels = c(0, 1), labels = c("Unchecked", "Checked")),
```

#### Exceptions — `.Text` not required

| Exception | Reason |
|---|---|
| Pure **continuous** measurements | Age, income, financial metrics, scale totals, times — no meaningful discrete label set |
| Free-text `.Ori` fields | Preserved verbatim; content is unpredictable |
| `.Rescaled0.Num` variants | Scoring transformations of an already-labelled `.Num`; the parent `.Text` provides readability |
| `.Score.Num` variants | Risk scores used only in arithmetic; the item-level `.Text` already provides readability |

**Enforcement:** The descriptive statistics skill requires a `.Text` variant to produce frequency tables. If a variable is binary or ordinal and will appear in any descriptive table, `.Text` is **mandatory** — not optional.

---

## Variable Labels

Every derived variable — `.Ori`, `.Text`, `.Num`, `.Coded`, `.Score.Num`,
`.Date`, `.DateTime` — **must** have a human-readable label assigned in the
`labelled::var_label()` block at the end of the script. A variable without a
label is incomplete.

### Coverage rule — every variable, every suffix

Labels are assigned **once per variable name + suffix combination**. If both
`.Text` and `.Num` exist for a variable, both must appear in the labels list
with distinct label strings. No variant may be silently omitted.

```r
# ✅ CORRECT — both variants labelled
labelled::var_label(project_dat) <- list(
  Gender.Text = "Gender (Male/Female)",
  Gender.Num  = "Gender — original code (1=Male, 2=Female)",
  ...
)

# ❌ WRONG — .Num labelled but .Text omitted
labelled::var_label(project_dat) <- list(
  Gender.Num  = "Gender (1=Male, 2=Female)",
  # Gender.Text has no label — breaks descriptive reporting
  ...
)
```

### What each label must convey

The label string must be **self-standing** — a reader who has never seen the
codebook should immediately understand what the variable contains. Each suffix
type has a standard template:

| Suffix | Label must include | Example |
|---|---|---|
| `.Text` | Construct name + response range in plain English | `"CEI: Ease of Use (Very poor to Very good)"` |
| `.Num` | Construct name + numeric coding key | `"CEI: Ease of Use (1=Very poor to 5=Very good)"` |
| `.Score.Num` | Construct name + risk direction | `"CSI: Q1 Recommend product risk score (0=PASS, 1=FLAG)"` |
| `.Rescaled0.Num` | Construct name + note that it is 0-based | `"CEI: Appetite — 0-based rescale (0=Very poor to 4=Very good)"` |
| `.Ori` | Raw archive note + coding key if applicable | `"Gender — raw CRM code (1=Male, 2=Female)"` |
| `.Date` / `.DateTime` | Construct name + format | `"Account opening date (YYYY-MM-DD)"` |
| Derived binary flag `.Num` | PASS/FAIL direction and threshold | `"Attrition: Low engagement risk — engagement thresholds (0=PASS, 1=FAIL)"` |

For checkbox items, always use this pattern:

```r
Issue_Category_X.Num  = "Condition X (0=Unchecked, 1=Checked)",
Issue_Category_X.Text = "Condition X (Unchecked/Checked)",
```

### Label length

Keep labels under **100 characters**. For multi-level factors, list only the
anchor labels (first and last), not every level:

```r
# ✅ Good — anchors only
DFI_App_Navigation.Text = "DFI: App navigation ability (Operates independently to Does not use telephone)",

# ❌ Too long — every level in the label
DFI_App_Navigation.Text = "DFI: App navigation use (Navigates app independently / Uses main features only / Browses but does not transact / Does not use the app at all)",
```

### Example labels block

```r
labelled::var_label(project_dat) <- list(

  ##---------------------------------------------------------------
  ##              Demographics                                   --
  ##---------------------------------------------------------------

  Gender.Ori  = "Gender — raw CRM code (1=Male, 2=Female)",
  Gender.Text = "Gender (Male/Female)",
  Gender.Num  = "Gender — original code (1=Male, 2=Female)",

  Age.Num     = "Age at assessment (years)",

  Education.Text = "Highest education level (Primary to Postgraduate)",
  Education.Num  = "Education — ordinal code (1=Primary to 5=Postgraduate)",

  ##---------------------------------------------------------------
  ##              Checkbox battery (e.g. issue category)        --
  ##---------------------------------------------------------------

  # .Num = numeric 0/1 coding; .Text = Unchecked/Checked factor
  Issue_Billing.Num  = "Billing issue — self-reported (0=Unchecked, 1=Checked)",
  Issue_Billing.Text = "Billing issue — self-reported (Unchecked/Checked)",

  ##---------------------------------------------------------------
  ##              Likert scale (e.g. CEI)                      --
  ##---------------------------------------------------------------

  CEI_Ease_of_Use.Text = "CEI: Ease of Use (Very poor to Very good)",
  CEI_Ease_of_Use.Num  = "CEI: Ease of Use (1=Very poor to 5=Very good)",
  CEI_Total.Num     = "CEI total score (4-20; lower = higher customer effort)",
  CEI_Risk.Text     = "CEI effort risk (Not At Risk / At Risk; threshold <=15)",

  ##---------------------------------------------------------------
  ##              Derived binary flag (e.g. Attrition)              --
  ##---------------------------------------------------------------

  Attrition_Engagement.Num  = "Attrition: Low engagement — engagement threshold (0=PASS, 1=FAIL)",
  Attrition_Engagement.Text = "Attrition: Engagement risk category (PASS/FAIL)",

  ##---------------------------------------------------------------
  ##              Score.Num pattern (e.g. CSI)                 --
  ##---------------------------------------------------------------

  CSI_Recommend.Text      = "CSI: Q1 Recommend product (Yes/No)",
  CSI_Recommend.Num       = "CSI: Q1 Recommend product — original code (1=Yes, 2=No)",
  CSI_Recommend.Score.Num = "CSI: Q1 Recommend product risk score (0=PASS, 1=FLAG)"
)
```

### Enforcement

After writing the labels block, scan the list of column names in the processed
dataset and confirm every `.Text`, `.Num`, `.Coded`, and `.Score.Num` column
appears exactly once in the labels list. Variables intentionally left unlabelled
(e.g., CRM admin flags kept only for audit) must have a brief inline comment
explaining why:

```r
# Not labelled — CRM admin/completion flags; excluded from all analysis outputs
# crm_event_name, survey_completion_status
```

---

### Examples

```r
# âœ… CORRECT â€” Affordability ratio derived from .Num columns (threshold logic, .Num is right choice)
project_dat <- project_dat %>%
  dplyr::mutate(
    Income.Num     = Spending.Num / (Income.Num / 12),
    Affordability_Cat.Text = dplyr::case_when(
      Income.Num < 25000              ~ "Low income",
      Income.Num >= 25000 & Income.Num < 50000 ~ "Normal",
      Income.Num >= 50000 & Income.Num < 100000 ~ "High income",
      Income.Num >= 100000               ~ "Very high income",
      TRUE                        ~ NA_character_
    ),
    Affordability_Cat.Text = factor(
      x      = Affordability_Cat.Text,
      levels = c("Low income", "Normal", "High income", "Very high income"),
      ordered = TRUE
    )
  )

# âœ… CORRECT â€” Age group derived from Age.Num (.Num is right for numeric bands)
project_dat <- project_dat %>%
  dplyr::mutate(
    Age_Group.Text = dplyr::case_when(
      Age.Num < 30              ~ "< 30",
      Age.Num >= 30 & Age.Num < 45 ~ "30â€“44",
      Age.Num >= 45 & Age.Num < 60 ~ "45â€“59",
      Age.Num >= 60             ~ "60+",
      TRUE                      ~ NA_character_
    ),
    Age_Group.Text = factor(
      x      = Age_Group.Text,
      levels = c("< 30", "30â€“44", "45â€“59", "60+"),
      ordered = TRUE
    )
  )

# âŒ WRONG â€” do NOT use .Ori as derivation input
# Income.Num = as.numeric(Spending.Ori) / (as.numeric(Income.Ori) / 12)  # Bad practice
```

### Ordering requirement â€” define before you reference

`dplyr::mutate()` evaluates assignments **sequentially from top to bottom**
within a single call. A variable you create on line N is available to
expressions on line N+1 onwards. If you reference a name that has not yet
been assigned in the current `mutate()`, dplyr resolves it against the
**input dataframe** â€” which will cause an error if the column does not
exist there, or silently use a stale value if it does.

**Rule:** Any variable you plan to reference inside a `mutate()` call must
be **defined earlier in the same call**, or in a **preceding `mutate()`
call**. This applies especially to:

- `.Num` item scores referenced by a composite total
- `.Text` factor columns referenced by a downstream `.Num` derivation
- Intermediate helper variables (e.g., a best-of-two score) referenced by
  a classification variable

**Common failure pattern â€” composite total defined before its components:**

```r
# âŒ WRONG â€” Fatigue_Total.Num references .Num columns that are
#            not yet defined at this point in the mutate() call.
dat <- dat %>%
  dplyr::mutate(
    Fatigue_Effort.Text = factor(x = fatigue_effort, ...),
    Fatigue_Motivation.Text  = factor(x = fatigue_motivation,  ...),

    # Total is placed HERE, but .Num columns are defined BELOW â€” ERROR.
    Fatigue_Total.Num = Fatigue_Effort.Num + Fatigue_Motivation.Num,

    Fatigue_Effort.Num = as.integer(Fatigue_Effort.Text) - 1L,
    Fatigue_Motivation.Num  = as.integer(Fatigue_Motivation.Text)  - 1L,
  )
```

**Correct pattern â€” components always before the composite:**

```r
# âœ… CORRECT â€” .Num columns are defined first, then the total.
dat <- dat %>%
  dplyr::mutate(
    Fatigue_Effort.Text = factor(x = fatigue_effort, ...),
    Fatigue_Motivation.Text  = factor(x = fatigue_motivation,  ...),

    # Step 1: derive .Num from .Text
    Fatigue_Effort.Num = as.integer(Fatigue_Effort.Text) - 1L,
    Fatigue_Motivation.Num  = as.integer(Fatigue_Motivation.Text)  - 1L,

    # Step 2: composite defined AFTER its components
    Fatigue_Total.Ori_Calc.Num = fatigue_tot,
    Fatigue_Total.Num = Fatigue_Effort.Num + Fatigue_Motivation.Num,
  )
```

**Checklist before finalising any `mutate()` block:**

1. For every variable on the right-hand side, scan upward in the same
   `mutate()` to confirm its definition appears before this line.
2. If a variable is defined in a separate `mutate()` call, confirm that
   call appears earlier in the pipe chain.
3. `.Ori_Calc.Num` archive lines (e.g., `Scale_Total.Ori_Calc.Num = raw_col`)
   are safe anywhere because they reference the raw input dataframe column,
   not a derived variable. Still, place them immediately before the
   corresponding re-derived `.Num` line for readability.
4. When in doubt, split the `mutate()` into two sequential calls â€” put
   all component derivations in the first, all composites in the second.

---

### Closing range gaps in numeric `case_when` conditions

When coding a continuous numeric variable using `dplyr::case_when()`, the
arms must form a **gapless, exhaustive partition** of the expected range.
A gap occurs when the final arm uses `<= lower_bound` (matching the
instrument definition verbatim from a table that lists discrete cut-offs)
while the preceding arm uses `>= upper_bound`, leaving a real-valued
interval (e.g., 11.19 < x < 11.20) uncovered. Values in that gap fall to
the `TRUE ~ NA` fallback, silently producing missing data for valid
observations.

**Why this happens:** Published scoring tables list integer or
one/two-decimal cut-offs (e.g., "11.19 sec or less"). However, the raw
data may contain floating-point values that lie strictly between 11.19 and
11.20 â€” for example, 11.195. Such a value satisfies neither
`Checkout_Time.Num <= 11.19` nor the preceding `Checkout_Time.Num >= 11.20`,
so it falls through to `NA`.

**Rule:** For the final catch-all arm of a contiguous numeric range
`case_when`, always use a **strict less-than** (`<`) against the boundary
that opens the preceding arm, rather than a `<=` against the boundary
stated in the instrument manual:

```r
# âŒ WRONG â€” gap exists for 11.19 < x < 11.20
UXB_Checkout.Num = dplyr::case_when(
  is.na(Checkout_Time.Num) | Checkout_Time.Num > 60  ~ 0L,
  Checkout_Time.Num >= 16.70                       ~ 1L,
  Checkout_Time.Num >= 13.70                       ~ 2L,
  Checkout_Time.Num >= 11.20                       ~ 3L,
  Checkout_Time.Num <= 11.19                       ~ 4L,   # gap: 11.19 < x < 11.20 â†’ NA
  TRUE                                          ~ NA_integer_
),

# âœ… CORRECT â€” use < 11.20 to close the gap
# WARNING: The instrument definition states "â‰¤ 11.19 sec = 4 pts". This arm
# uses < 11.20 instead of <= 11.19 to close the floating-point gap between
# the two boundaries. The difference (11.19 < x < 11.20) is practically
# negligible but prevents valid observations from being silently coded as NA.
UXB_Checkout.Num = dplyr::case_when(
  is.na(Checkout_Time.Num) | Checkout_Time.Num > 60  ~ 0L,
  Checkout_Time.Num >= 16.70                       ~ 1L,
  Checkout_Time.Num >= 13.70                       ~ 2L,
  Checkout_Time.Num >= 11.20                       ~ 3L,
  Checkout_Time.Num <  11.20                       ~ 4L,   # closes gap; see WARNING above
  TRUE                                          ~ NA_integer_
),
```

**When to apply:**

- Any contiguous downward range where each arm uses `>= threshold` and the
  final arm would naturally be `<= (threshold - epsilon)`.
- Replace the final `<= lower_bound` with `< upper_bound` where
  `upper_bound` is the threshold from the immediately preceding arm.

**Required documentation:**

1. **In the R script**: add an inline `# WARNING:` comment on the arm
   explaining that the condition deviates from the instrument definition
   to close a floating-point gap, and state the practically negligible
   nature of the difference.
2. **In any generated data preparation report or walkthrough**: flag the
   variable under a "Logic Adjustments" or "Coding Notes" section,
   describing the gap and the resolution chosen. This ensures the audit
   trail is explicit.

---

## Composite Index Validation

When a composite or index score (comprising multiple component variables) already
exists as a pre-computed variable in the raw dataset, **do not simply rename it**.
Instead:

1. **Archive the original** pre-computed value under a `.Ori_Calc.Num` suffix,
   to preserve it for cross-checking.
2. **Re-derive the composite** from scratch using the component `.Num` columns,
   naming it with the standard `.Num` suffix.
3. **Add a verification check** at the end of the script that compares the two
   versions row-by-row and raises an error if any discrepancies are found.

This applies **only to composite/index variables** â€” variables whose value is
defined as a sum, mean, or structured aggregation of multiple component items â€”
where a corresponding raw pre-computed column already exists in the source data.
It does **not** apply to simple renames of single-item measurements (e.g., age,
income, individual scale items).

**When to apply this rule:**
- âœ… Scale totals (e.g., `churn_tot` = sum of 5 CHURN items)
- âœ… Domain scores (e.g., `uxb_tot` = sum of 3 UXB sub-scores)
- âœ… Item battery totals (e.g., `cei_tot` = sum of 3 CEI items)
- âŒ Single measurements (age, income, individual Likert items)
- âŒ Instrument-specific utility indices computed via external tariffs (e.g.,
  PSI composite index), where re-derivation is not straightforward

**Pattern:**

```r
# Step 1: Archive the original pre-computed value
Scale_Total.Ori_Calc.Num = raw_total_column,

# Step 2: Re-derive from component .Num columns
Scale_Total.Num = Item_A.Num + Item_B.Num + Item_C.Num,
```

```r
# Step 3: Verification block (at the end of the script, after all processing)

##================================================================
##              Composite Index Verification                    ==
##================================================================

# Compare re-derived composites against original raw values.
# There should be ZERO discrepancies. If any are found, the raw
# data contains scoring errors that must be investigated.

composite_check <- data.frame(
  Scale         = character(),
  Recomputed    = character(),
  Original      = character(),
  N_Discrepancy = integer(),
  stringsAsFactors = FALSE
)

# Helper: count mismatches ignoring rows where either value is NA
count_mismatch <- function(recomputed, original) {
  both_present <- !is.na(recomputed) & !is.na(original)
  sum(recomputed[both_present] != original[both_present])
}

composite_check <- rbind(composite_check, data.frame(
  Scale         = "Scale_Total",
  Recomputed    = "Scale_Total.Num",
  Original      = "Scale_Total.Ori_Calc.Num",
  N_Discrepancy = count_mismatch(project_dat$Scale_Total.Num,
                                 project_dat$Scale_Total.Ori_Calc.Num)
))

# Print summary
print(composite_check)

# Halt with an error if any discrepancies are found
if (any(composite_check$N_Discrepancy > 0)) {
  stop(
    "\n\n*** COMPOSITE INDEX VERIFICATION FAILED ***\n",
    "The following composites differ from their original raw values:\n",
    paste(
      composite_check$Scale[composite_check$N_Discrepancy > 0],
      composite_check$N_Discrepancy[composite_check$N_Discrepancy > 0],
      sep = ": ",
      collapse = "\n"
    ),
    "\n\nInvestigate the raw data and scoring algorithm before proceeding.\n"
  )
} else {
  message("âœ“ All composite indices match their original raw values. No discrepancies.")
}
```

> **Note on `.Ori_Calc.Num` vs `.Ori`:** The `.Ori` suffix is reserved for raw
> unprocessed input values directly from the source file. `.Ori_Calc.Num` marks
> a value that came from the source file but is itself a calculation â€” it exists
> so we can audit the original computation, not as a raw archive.

### Hierarchical Composites (domains within a total)

Many survey instruments have a **two-level structure**: raw items â†’ domain
scores â†’ overall total. Examples: UXB (Browse / Search / Checkout â†’
Total), CEM (6 domains â†’ IC Total), NPS-E (NPS items + extended item â†’
Total).

Apply the `.Ori_Calc.Num` + re-derivation + verification pattern **at every
level** of the hierarchy, not just at the total level:

**Rule:** For each structural level at which a pre-computed value exists in the
raw dataset:

1. **Domain level** â€” if the raw file contains a pre-computed domain score
   (e.g., `uxb_browse`), archive it as `Domain.Ori_Calc.Num` and re-derive
   the domain score from its constituent raw item variables using the
   instrument's published scoring algorithm. Add the domain pair to the
   verification table.
2. **Total level** â€” archive the pre-computed total as `Scale_Total.Ori_Calc.Num`
   and re-derive it by summing the **re-derived** domain `.Num` columns (not the
   `.Ori_Calc.Num` values). Add the total pair to the verification table.
3. **Order in script** â€” always compute in bottom-up order: raw items â†’ domain
   scores â†’ total. The re-derived total depends on the re-derived domains, which
   depend on the raw items.

**Pattern:**

```r
# â”€â”€ Domain level â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
# Archive original domain score, then re-derive from raw items.
Scale_DomainA.Ori_Calc.Num = raw_domain_a_score,
Scale_DomainA.Num = dplyr::case_when(
  is.na(Item_1.Num) | is.na(Item_2.Num) ~ NA_integer_,
  Item_1.Num == 0                        ~ 0L,   # stop-rule: if A fails, B skipped
  Item_2.Num == 0                        ~ 1L,   # etc.
  # ... full scoring algorithm per instrument manual
  TRUE                                   ~ NA_integer_
),

Scale_DomainB.Ori_Calc.Num = raw_domain_b_score,
Scale_DomainB.Num = dplyr::case_when(
  is.na(Raw_Time.Num)   ~ NA_integer_,
  Raw_Time.Num >  6.52  ~ 1L,
  Raw_Time.Num <= 3.62  ~ 4L,
  # ... full scoring bands
  TRUE                  ~ NA_integer_
),

# â”€â”€ Total level â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
# Derive total from re-derived domains (not from Ori_Calc columns).
Scale_Total.Ori_Calc.Num = raw_total_score,
Scale_Total.Num = Scale_DomainA.Num + Scale_DomainB.Num,
```

```r
# â”€â”€ Verification block (cover all levels) â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
composite_check <- rbind(composite_check,
  data.frame(Scale = "Scale_DomainA", Recomputed = "Scale_DomainA.Num",
             Original = "Scale_DomainA.Ori_Calc.Num",
             N_Discrepancy = count_mismatch(dat$Scale_DomainA.Num,
                                            dat$Scale_DomainA.Ori_Calc.Num)),
  data.frame(Scale = "Scale_DomainB", Recomputed = "Scale_DomainB.Num",
             Original = "Scale_DomainB.Ori_Calc.Num",
             N_Discrepancy = count_mismatch(dat$Scale_DomainB.Num,
                                            dat$Scale_DomainB.Ori_Calc.Num)),
  data.frame(Scale = "Scale_Total", Recomputed = "Scale_Total.Num",
             Original = "Scale_Total.Ori_Calc.Num",
             N_Discrepancy = count_mismatch(dat$Scale_Total.Num,
                                            dat$Scale_Total.Ori_Calc.Num))
)
```

**When to apply:** Any time a structured instrument has both domain-level and
total-level pre-computed columns in the raw dataset AND a published scoring
algorithm (e.g., UXB, NPS-E). If only the total is pre-computed (not the
domains), apply the pattern at the total level only.

---

## Output

Save with date-stamped filenames in both formats:

```r
# Save as RData (preserves R types).
save(project_dat, file = ".//3. Data//2. Processed//project_dat__YYYYMMDD.RData")

# Save as CSV (portable).
write.csv(x = project_dat, file = ".//3. Data//2. Processed//project_dat__YYYYMMDD.csv",
          row.names = FALSE)
```

Comment out the save calls by default so they don't run accidentally.

---

## Companion HTML Documentation Report

Every data preparation script **must** be accompanied by a companion R Markdown
(`.Rmd`) file that renders to a self-contained HTML report documenting every step
performed. The report is the permanent research record â€” it proves what was done,
why, and what the data looks like before and after.

### Dual-Output Workflow

When generating code, always produce **two files**:

| File | Purpose |
|------|---------|
| `project_data_preparation.R` | Executable script (as before) |
| `project_data_preparation_report.qmd` | Documentation report â†’ HTML (Quarto) |

The `.Rmd` file re-uses the same logic from the `.R` script but wraps it inside
code chunks with narrative text and summary tables between them. It does **not**
`source()` the `.R` file â€” it contains its own self-contained code so the report
is fully reproducible from a single file.

### Report YAML Header

Use this exact YAML front-matter structure for a **Quarto (`.qmd`)** report:

```yaml
---
title: "Data Preparation Report: [Project Name]"
subtitle: "Variable Codebook & Processing Documentation"
date: today
date-format: "DD MMMM YYYY"
execute:
  echo: false
  warning: false
  message: false
  cache: false
format:
  html:
    theme: flatly
    toc: true
    toc-float: true
    toc-depth: 3
    number-sections: true
    code-fold: true
    code-summary: "Show code"
    embed-resources: true
    df-print: kable
editor:
  mode: source
---
```

> **How code visibility works in Quarto**: `execute: echo: false` hides all
> code output by default across every chunk. `code-fold: true` then adds a
> per-chunk **"Show code"** toggle button so readers can inspect specific chunks
> on demand. This combination is reliable and straightforward â€” unlike R Markdown
> where `code_folding` interacts unpredictably with the `echo` global setting.
> The setup chunk should also carry `#| include: false` to suppress it entirely.

### Required Report Sections

The report **must** contain all of the following sections in this order. Read
`references/report-template.Rmd` for the full template with code patterns.

#### 1. Setup (hidden chunk)

A setup chunk with `#| include: false` that loads libraries and the processed
dataset. All subsequent chunks reference the objects created here. Because
`execute: echo: false` is set globally in the YAML, no additional echo options
are needed in individual chunks.

#### 2. Dataset Overview

A top-level summary showing:

- **Source file**: path, format, and date read
- **Dimensions before cleaning**: `nrow()` x `ncol()` of `_dat.ori`
- **Dimensions after cleaning**: `nrow()` x `ncol()` of the final `_dat`
- **Observations removed** (if any filtering occurred): count and reason
- **Key identifiers**: e.g., `ResponseID`, panel ID

Present this as a clean summary table using `knitr::kable()`.

#### 3. Variable Dictionary

A comprehensive table documenting **every variable** in the final dataset. Each
row describes one variable with the following columns:

| Column | Description |
|--------|-------------|
| **Variable** | Final variable name (e.g., `Gender.Text`) |
| **Source** | Original raw column name (e.g., `Q3`) |
| **Type** | R type after processing (`factor`, `numeric`, `character`, `Date`) |
| **Role** | `Original (.Ori)`, `Recoded (.Text)`, `Numeric (.Num)`, `Derived`, `Composite` |
| **Levels / Range** | Factor levels in order, or numeric range `[min, max]` |
| **Missing (n / %)** | Count and percentage of `NA` values |
| **Notes** | Recoding logic, reverse-coding, special handling |

Build this table programmatically using a combination of `sapply()` / `purrr::map()`
over the final dataset columns. Group rows by thematic section (Demographics,
Attitudes, Media Usage, etc.) using `kableExtra::pack_rows()` or section sub-headers.

#### 4. Preprocessing Steps Log

A numbered, narrative list of every transformation applied, in execution order.
Each entry states:

- **What** was done (e.g., "Trimmed whitespace and converted blanks to NA")
- **Which variables** were affected (list them, or say "all character columns")
- **Why** (e.g., "Qualtrics exports include trailing spaces that cause factor mismatches")
- **Impact** (e.g., "142 blank strings converted to NA across 23 columns")

Organize under sub-headings matching the script's `bannerCommenter` sections:

```markdown
### 4.1 Initial Cleaning
### 4.2 Values Treated as Missing Before Type Conversion
### 4.3 Variable Renaming
### 4.4 Demographic Recoding
### 4.5 Likert Scale Recoding
### 4.6 Composite Index Construction
### 4.7 Derived Variables
```

Section 4.2 ("Values Treated as Missing") is **mandatory** whenever any type
conversion occurs. It must present a table listing each variable, the original
value(s) recoded to `NA`, the target type, and the count of affected entries.

Include before/after comparison tables or frequency tables where they add clarity
(e.g., show `table()` output for a recoded factor to confirm level counts).

#### 5. Data Quality & Diagnostics

Summarize data quality issues discovered during preparation:

- **Missing data summary**: A table showing missingness by variable (count and %)
  sorted from highest to lowest. Flag variables exceeding 10% missingness.
- **Observations removed**: If rows were filtered out, state the criteria and
  count (e.g., "15 test/preview responses removed based on `Status != 'IP Address'`")
- **Duplicate check**: Whether duplicate IDs were found and how they were handled
- **Value anomalies**: Unexpected values encountered during recoding (e.g.,
  "3 responses had 'Stronlgy Agree' â€” treated as 'Strongly Agree' after trimming")

#### 6. Assumptions & Limitations

An explicit bullet list of:

- Assumptions made during coding (e.g., "Likert items treated as interval-level
  for composite mean computation")
- Unresolved ambiguities (e.g., "Items q14 and q17 have identical wording
  in the codebook â€” assumed distinct based on position")
- Known limitations (e.g., "Income variable has 22% missing â€” composite indices
  involving income should be interpreted with caution")
- Scope boundaries (e.g., "Outlier detection was not performed â€” variables retain
  their full observed range")

#### 7. Session Information

End with `sessionInfo()` for full reproducibility:

```r
sessionInfo()
```

### Report Styling Conventions

- Use `knitr::kable()` with `kableExtra::kable_styling(bootstrap_options = c("striped", "hover", "condensed"))` for all tables
- Wrap long tables in `kableExtra::scroll_box()` when they exceed 20 rows
- Use `code_folding: hide` so code is available but not visually dominant
- Keep narrative text concise â€” one to two sentences per preprocessing step
- Use backtick formatting for variable names inline: `` `Variable.Text` ``
- Tables must be programmatically generated from the data, not hardcoded

### Synchronization Rules

The `.Rmd` report and `.R` script must stay perfectly synchronized:

1. **Same logic** â€” Every `rename()`, `mutate()`, `case_when()`, and `filter()`
   in the script must appear in the report's setup chunk
2. **Same variable names** â€” The variable dictionary must reflect exactly the
   columns produced by the script
3. **Same output** â€” The report's setup chunk must produce the identical
   `project_dat` object that the script produces
4. **Single source of truth** â€” If the user later modifies the `.R` script, the
   `.Rmd` should be updated to match (and vice versa). Remind the user of this
   when delivering the files.

### Library Additions for Reports

Add these to the library block when generating reports:

```r
library(knitr)
library(kableExtra)
library(rmarkdown)
```

---

## Style Notes

- Use `dplyr::` namespace prefix on all dplyr functions
- Use `//` path separators (Windows R convention)
- Chain rename and mutate in a single pipe where possible
- One blank line between variable blocks within mutate
- Comments above each coding block explaining what it does
- `TRUE ~ NA_character_` or `TRUE ~ NA_real_` as the default case_when fallthrough
- **Group related steps in a single `mutate()` block.** Within a given section,
  keep related data preparation steps together in one `mutate()` call rather
  than splitting them into many small separate blocks. This produces more
  concise, readable scripts.

  **dplyr evaluates `mutate()` expressions sequentially, left-to-right.**
  A column defined earlier in the same `mutate()` call is immediately available
  to subsequent expressions in that same call â€” no separate `mutate()` block is
  needed just to reference it. For example, creating `Attrition_Engagement.Num` and then
  summing it into `Attrition_Total.Num` in the same `mutate()` is fully valid.
  (This behaviour is explicitly documented in the dplyr reference:
  *"Newly created variables are available immediately."*)

  Only start a new `mutate()` block when there is a genuine **context change**:
  - Switching to `dplyr::rowwise()` or `dplyr::group_by()` semantics
  - A clearly distinct thematic section that benefits from a separate pipeline
    step for readability (e.g., moving from raw recoding to composite scoring)
  **Never** break a `mutate()` into two just because one column logically
  "feeds" another â€” sequential placement within the same block is sufficient.
- **Pre-conversion NA handling before every type cast.** Before any
  `as.numeric()`, `as.integer()`, `as.Date()`, or similar conversion, identify
  and explicitly recode values that would silently become `NA` (see the
  "Pre-Conversion NA Handling" section above). Document these in the report.
- **Enumerate all expected outcomes in `case_when` â€” never use `TRUE ~ value`
  as a silent catch-all for valid scores.** Every `case_when` block used for
  scoring or categorisation must list **every meaningful outcome explicitly**:
  the FAIL arm(s) and the PASS arm(s). Reserve `TRUE ~ NA_integer_` (or the
  appropriate `NA_*` type) as the final line to catch genuinely unexpected or
  unmapped values â€” not as a shortcut for "everything else passes". Using
  `TRUE ~ 0L` to mean "all remaining cases are 0" is forbidden because it
  silently absorbs data errors, unexpected levels, and future-added categories
  into a valid score without warning.

  **Pattern to follow:**
  ```r
  # âœ… CORRECT â€” all outcome arms explicit; TRUE ~ NA catches only the unexpected
  Variable.Num = dplyr::case_when(
    is.na(Source.Text)                            ~ NA_integer_,   # missing â†’ NA
    Source.Text == "Low"                          ~ 1L,            # FAIL condition
    Source.Text %in% c("Moderate", "High")        ~ 0L,            # PASS condition
    TRUE                                          ~ NA_integer_    # unexpected â†’ NA
  )

  # âŒ AVOID â€” TRUE ~ 0L silently treats missing/unexpected levels as PASS
  Variable.Num = dplyr::case_when(
    is.na(Source.Text)   ~ NA_integer_,
    Source.Text == "Low" ~ 1L,
    TRUE                 ~ 0L   # BAD: absorbs anything into 0 without warning
  )
  ```

- **Never use `dplyr::if_else()` in data preparation â€” always use `case_when`.**
  Even for continuous numeric variables (total scores, physical measurements),
  `dplyr::if_else()` should be avoided in favour of `dplyr::case_when()`.
  `case_when` forces you to:
  1. Write an explicit `is.na()` guard as the first arm
  2. State both the PASS and FAIL condition explicitly
  3. Catch any remaining unexpected values with `TRUE ~ NA_*`

  With `if_else(condition, true_val, false_val)` the false branch silently
  absorbs **everything** that is not `TRUE` â€” including any unexpected values.
  Although `dplyr::if_else` does propagate `NA` correctly (unlike base
  `ifelse`), the explicit `is.na()` arm in `case_when` makes the intent
  self-documenting and auditable.

  ```r
  # âŒ AVOID â€” even for continuous inputs
  CEI_Risk.Text = factor(
    x = dplyr::if_else(CEI_Total.Num <= 15, "At Risk", "Not At Risk"),
    levels = c("Not At Risk", "At Risk")
  )

  # âœ… CORRECT â€” explicit NA guard and both condition arms stated
  CEI_Risk.Text = factor(
    x = dplyr::case_when(
      is.na(CEI_Total.Num)  ~ NA_character_,
      CEI_Total.Num <= 15   ~ "At Risk",
      CEI_Total.Num >  15   ~ "Not At Risk",
      TRUE                   ~ NA_character_   # unexpected â†’ NA
    ),
    levels = c("Not At Risk", "At Risk")
  )

  # âŒ AVOID â€” categorical raw codes; unexpected code silently â†’ 0L
  CSI_Recommend.Num = dplyr::if_else(csi_recommend_product == 2, 1L, 0L)

  # âœ… CORRECT â€” all valid levels enumerated; unexpected â†’ NA
  CSI_Recommend.Num = dplyr::case_when(
    is.na(csi_recommend_product)  ~ NA_integer_,
    csi_recommend_product == 1    ~ 0L,     # PASS: Yes
    csi_recommend_product == 2    ~ 1L,     # FAIL: No
    TRUE                         ~ NA_integer_
  )
  ```

- **Never inline type conversions inside derived variable expressions.** If a
  derivation requires a column in a different type (e.g., converting a character
  field to numeric for arithmetic), create a proper named `.Num` column for it
  first and then reference that column. Inline casts like `as.numeric(X.Ori)`
  inside a `case_when` or formula are hard to read, bypass the suffix naming
  convention, and cannot be audited or labelled independently.

  ```r
  # âœ… CORRECT â€” explicit named column, then clean derivation
  UXB_Search_Queries.Num = as.numeric(UXB_Search_Queries.Ori),   # created first
  Search_Rate.Num    = UXB_Search_Queries.Num / Search_Time.Num,

  # âŒ AVOID â€” inline cast inside the expression
  Search_Rate.Num = as.numeric(UXB_Search_Queries.Ori) / Search_Time.Num,
  ```

- **Bracket all arithmetic sub-expressions to make operator precedence
  explicit.** Whenever a derivation contains a mix of arithmetic operators
  (`/`, `*`, `+`, `-`) and relational or logical operators (`>=`, `<`, `&`,
  `|`), wrap the arithmetic portion in parentheses so that the order of
  evaluation is unambiguous to any reader â€” even one unfamiliar with R's
  precedence rules.

  ```r
  # âœ… CORRECT â€” brackets make the arithmetic boundary explicit
  (UXB_Search_Queries.Num / Search_Rate_Best.Num) >= 1.0 ~ 0L,

  # âŒ AVOID â€” relies on implicit precedence; ambiguous at a glance
  UXB_Search_Queries.Num / Search_Rate_Best.Num >= 1.0 ~ 0L,
  ```



