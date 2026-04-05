# Recoding Patterns Reference

Five core patterns appear across all data preparation scripts. Choose the pattern
that matches the data source and variable type.

> **Key rule (see SKILL.md Constraints):** `.Ori` columns are raw archives.
> They may only be used to produce the *first* `.Text` or `.Num` column for a
> variable. All subsequent derivations — composites, categories, dummies,
> aggregates — **must** reference the `.Num` or `.Text` version.

---

## Pattern 1: Numeric-Coded Originals (SPSS / WVS style)

**When to use:** Variables arrive as integers where specific negative values indicate
missing data (e.g., -1 = "Don't know", -2 = "No answer", -5 = "Missing").
Optionally reverse-code so higher = more.

```r
# Without reverse coding
Variable.Num = case_when(
  Variable.Ori %in% c(-1, -2, -5) ~ NA_real_,
  TRUE ~ as.numeric(Variable.Ori)
),

# With reverse coding (original: 1=high, 4=low -> recoded: 1=low, 4=high)
Variable.Num = case_when(
  Variable.Ori %in% c(-1, -2, -4, -5) ~ NA_real_,
  Variable.Ori == 1 ~ 4,
  Variable.Ori == 2 ~ 3,
  Variable.Ori == 3 ~ 2,
  Variable.Ori == 4 ~ 1,
  TRUE ~ NA_real_
),

# With text labels
Variable.Text = case_when(
  Variable.Ori == 1 ~ "Very good",
  Variable.Ori == 2 ~ "Fairly good",
  Variable.Ori == 3 ~ "Fairly bad",
  Variable.Ori == 4 ~ "Very bad",
  TRUE ~ NA_character_
),
Variable.Text = factor(x = Variable.Text, levels = c("Very good", "Fairly good", "Fairly bad", "Very bad")),
```

---

## Pattern 2: Text-Coded Originals (Qualtrics / Excel)

**When to use:** Variables arrive as text strings (survey response labels). Convert
to factor for ordered representation, then to integer for numeric analysis.

```r
# Two-step: factor then numeric
Variable.Text = factor(
  x      = trimws(x = Variable.Ori, which = "both"),
  levels = c("Strongly disagree", "Disagree", "Uncertain", "Agree", "Strongly agree")
),
# For Likert-type items: subtract 1L so .Num starts at 0 (0=Strongly disagree, ..., 4=Strongly agree).
# For non-Likert variables (age, income, counts, etc.) omit the - 1L.
Variable.Num = as.integer(Variable.Text) - 1L,  # Derived from .Text, not .Ori

# With explicit ordinal coding (when integer position doesn't match desired codes).
# Source .Text from .Ori once, then derive .Coded from .Text.
Variable.Text = factor(
  x = trimws(Variable.Ori, which = "both"),
  levels = c("Not at all likely", "A little likely", "Somewhat likely",
             "Very likely", "Extremely likely")
),
Variable.Coded = dplyr::case_when(
  Variable.Text == "Not at all likely"  ~ 0,   # 0-based for Likert items
  Variable.Text == "A little likely"    ~ 1,
  Variable.Text == "Somewhat likely"    ~ 2,
  Variable.Text == "Very likely"        ~ 3,
  Variable.Text == "Extremely likely"   ~ 4,
  TRUE ~ NA_real_
),  # .Coded references .Text (already processed), never .Ori
```

---

## Pattern 3: Batch Likert Encoding (many items, same scale)

**When to use:** 5+ items share the same response scale. Use `across()` to avoid
repeating the same factor/numeric conversion for each item.

```r
# Step 1: Factor conversion for all items at once
across(
  .cols  = c(item_01, item_02, item_03, item_04, item_05),
  .fns   = ~ factor(
    x      = trimws(.x, which = "both"),
    levels = c("Strongly disagree", "Disagree", "Neutral", "Agree", "Strongly agree")
  ),
  .names = "{.col}.Text"
),

# Step 2: Numeric conversion
# For Likert-type items: subtract 1L so .Num starts at 0.
# For non-Likert variables, omit - 1L.
across(
  .cols  = ends_with(".Text"),     # or list explicitly
  .fns   = ~ as.integer(.x) - 1L,  # 0=Strongly disagree, ..., 4=Strongly agree
  .names = "{str_replace(.col, '.Text', '.Num')}"
),
```

**Note:** The user's existing scripts tend to write each item individually (not
batched). When generating new code, prefer batch encoding for 5+ items with
identical scales, but write individual blocks for items with unique response
options or special handling.

---

## Pattern 4: Factor-Encoded SPSS Data

**When to use:** `foreign::read.spss()` with `use.value.labels = TRUE` creates
factors whose **levels** are numeric strings (e.g., "0", "1", "2", ..., "10").
Standard `as.numeric()` on the factor returns the internal integer codes, not
the actual values. Use this pattern instead.

```r
# Correct extraction of numeric values from SPSS factor levels
Variable.Num = as.numeric(levels(Variable.Ori))[Variable.Ori],
```

---

## Pattern 5: Numeric with String Missing Values

**When to use:** A column is read as character because it contains entries like
"unknown" or "missing" alongside numeric values.

```r
# Two-step: replace string missings then convert
Variable.Num = case_when(
  Variable == "unknown" ~ NA_character_,
  TRUE ~ Variable
),
Variable.Num = as.numeric(Variable.Num),

# Or using the helper function:
Variable.Num = recode_numeric_missing(x = Variable, na_strings = c("unknown", "")),
```

---

## Categorical Recoding Patterns

### Collapse open-ended / "Others" responses
```r
# Derive from .Text (already processed), not from .Ori
Variable.Text = dplyr::case_when(
  Variable.Text %in% c("Don't Know/Prefer not to say",
                       "Not applicable to current situation") ~ NA_character_,
  Variable.Text == "Others: (specify)" ~ "Other",
  TRUE ~ as.character(Variable.Text)  # Ensure output is character if input was factor
),
```

### Create simplified / dichotomized version
```r
# Derive from .Text (already processed), not from .Ori
Region_Simplified.Text = dplyr::case_when(
  Region.Text %in% c("Northeast", "Midwest", "Southeast") ~ as.character(Region.Text),
  TRUE ~ NA_character_
),
```

### Binary dummy coding
```r
# Reference .Text for label-based conditions
Brand_Preference_Select = dplyr::case_when(
  Brand_Preference__pre.Text == "Premium Select (PS)" ~ 1,
  TRUE ~ 0
),
```

### Clean SPSS text artifacts
```r
# Remove embedded image tags from SPSS factor labels
Variable.Text = str_replace_all(
  string      = Variable.Ori,
  pattern     = '\\{#resource :\\"\\d*\\.jpg\\"#\\}</br>',
  replacement = ""
),
```
