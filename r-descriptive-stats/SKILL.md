---
name: r-descriptive-stats
description: >
  Generate a comprehensive descriptive statistics report for a research dataset as a
  self-contained R Quarto (.qmd) file plus a rendered HTML report. Use this skill
  whenever the user wants to: explore or describe a dataset in R; run descriptive
  statistics, univariate summaries, or variable distributions; check missing data
  patterns; compute pairwise correlations; test bivariate associations between
  predictors and a continuous outcome; detect outliers; perform pre–post or
  repeated-measures comparisons; or run psychometric network analysis on scale/Likert
  data. Trigger on phrases like "descriptive stats", "data description", "summarize
  the dataset", "run exploratory analysis", "check the data", "describe variables",
  "bivariate analysis", "test associations", "predictors of outcome",
  "pre-post comparison", "network analysis on my scale", or whenever the user hands
  you a prepared R dataset (.RData, .rds, .csv, .sav) and asks for an analysis or
  report. Do NOT trigger for inferential modeling, regression, or causal analysis —
  only for the descriptive/exploratory stage.
---

# R Descriptive Statistics Skill

You generate **two deliverables** every time:

1. A complete, executable **R Quarto `.qmd` file** — ready to render with `quarto render`
2. The **rendered HTML report** (and/or GitHub-flavored Markdown) produced by running that `.qmd`

Follow the conventions below precisely — they come from a mature analytical workflow refined across many marketing and consumer research projects and prioritize clarity, reproducibility, and honest reporting of data quality.

---

## Before You Write Anything

Ask (or infer from context) these things:

| Question | Why it matters |
|---|---|
| Where is the data file? (path + format) | Required to write the `load()`/`read_*()` call |
| What is the name of the R object after loading? | Required for all downstream `select()` calls |
| Are variables already recoded with the `.Text`/`.Num` suffix system? | If yes, apply the variant priority rule below: prefer `.Text` for binary/ordinal items; use `.Num` for composites and continuous measurements |
| Is there a grouping or arm variable (e.g. intervention vs control)? | Triggers subgroup network analysis |

If the user hasn't specified, make reasonable assumptions and note them in a **Setup Notes** section at the top of the rendered report.

### Automatic Detection

The report should automatically detect and adapt to dataset features rather than requiring the user to specify everything. Use this detection logic in the setup chunk:

```r
## --- Auto-detect variable types ---
detect_var_types <- function(dat) {
  types <- tibble::tibble(
    variable = names(dat),
    class    = sapply(dat, function(x) class(x)[1]),
    n_unique = sapply(dat, function(x) length(unique(na.omit(x)))),
    is_numeric = sapply(dat, is.numeric)
  ) |>
    dplyr::mutate(
      type = dplyr::case_when(
        # Suffix-based detection (highest priority — user's coding convention)
        stringr::str_detect(variable, "\\.Text$")     ~ "categorical",
        stringr::str_detect(variable, "\\.Num$")      ~ "ordinal_likert",
        stringr::str_detect(variable, "\\.Rev\\.Num$") ~ "ordinal_likert",
        # Class-based
        class %in% c("factor", "character")           ~ "categorical",
        class %in% c("Date", "POSIXct")               ~ "date",
        # Numeric heuristics
        is_numeric & n_unique == 2                     ~ "binary",
        is_numeric & n_unique <= 7                     ~ "ordinal_likert",
        is_numeric & n_unique > 7                      ~ "continuous",
        TRUE                                           ~ "other"
      )
    )
  types
}

## --- Detect pre-post pairs ---
detect_prepost_pairs <- function(dat) {
  nms <- names(dat)
  pairs <- list()
  # Pattern: baseline_X / outcome_Nm_X
  base_vars <- nms[stringr::str_detect(nms, "^baseline_")]
  for (bv in base_vars) {
    stem <- stringr::str_replace(bv, "^baseline_", "")
    post_match <- nms[stringr::str_detect(nms, paste0("^outcome_.*_", stem, "$"))]
    if (length(post_match) > 0)
      pairs[[stem]] <- list(pre = bv, post = post_match[1])
  }
  # Pattern: pre_X / post_X
  pre_vars <- nms[stringr::str_detect(nms, "^pre_")]
  for (pv in pre_vars) {
    stem <- stringr::str_replace(pv, "^pre_", "")
    post_match <- paste0("post_", stem)
    if (post_match %in% nms)
      pairs[[stem]] <- list(pre = pv, post = post_match)
  }
  pairs
}

## --- Detect multi-item scales ---
detect_scales <- function(dat, var_types) {
  likert_vars <- var_types |> dplyr::filter(type == "ordinal_likert") |> dplyr::pull(variable)
  if (length(likert_vars) < 5) return(list())
  # Group by common prefix (e.g., HBM_Susceptibility_1, HBM_Susceptibility_2)
  prefixes <- stringr::str_extract(likert_vars, "^[A-Za-z_]+(?=_?\\d+$)")
  if (all(is.na(prefixes))) return(list(default_scale = likert_vars))
  scale_groups <- split(likert_vars, prefixes)
  # Only keep groups with ≥3 items
  scale_groups <- purrr::keep(scale_groups, ~ length(.x) >= 3)
  scale_groups
}
```

Run this detection at the end of the setup chunk and store results. The rest of the report adapts based on what is detected (which sections to include, which tests to use).

### Variable Variant Selection Rule

When a dataset follows the `.Ori` / `.Text` / `.Num` / `.Score.Num` suffix system, apply these rules **before** building any variable list for a report section:

| Variable class | Preferred variant | Notes |
|----------------|-------------------|-------|
| Binary (2 categories) | `.Text` | Shows "Yes" / "No" or the actual label — never raw 0/1 codes |
| Ordinal / categorical (< 10 categories) | `.Text` | Labelled factor — always more readable than numeric codes |
| Ordinal / categorical (≥ 10 categories) | `.Num` | Too many levels for a useful factor; numeric is cleaner |
| Continuous / counts / composite totals | `.Num` | Scale totals, indices, lab values, age — numeric only. These naturally have no `.Text` counterpart. |
| Item risk scores (`.Score.Num`) | `.Score.Num` | Used when the scoring value differs from the response code (e.g., CSI) |

**Critical rules:**

1. **Never show both `.Text` and `.Num` for the same underlying variable** — pick one per the table above. This applies to all variable classes including composite risk categories. Showing both inflates variable counts and adds no information.
2. **Detection logic**: when building a variable list programmatically, drop any `.Num` variable if a `.Text` counterpart with the same stem exists and the `.Text` column has fewer than 10 distinct levels.
3. **The rule requires `.Text` to exist** — if a binary derived score (e.g. a 0/1 PASS/FAIL flag) has no `.Text` counterpart in the dataset, the rule cannot apply and it will remain as `.Num`. It is the **data preparation script's responsibility** to create `.Text` for every binary derived variable (not just raw survey items). If `CE_Engagement.Num` is binary, `CE_Engagement.Text` must be added to the data prep script as `factor(CE_Engagement.Num, levels = c(0, 1), labels = c("FAIL", "PASS"))`.

```r
# Helper: given a character vector of column names from a dataset,
# return only the preferred variant per the rule above.
select_preferred_variant <- function(all_vars, dat) {
  stems <- sub("\\.(Text|Num|Score\\.Num|Ori_Calc\\.Num|Rescaled0\\.Num)$", "", all_vars)
  result <- character(0)

  for (v in all_vars) {
    stem <- sub("\\.(Text|Num|Score\\.Num|Ori_Calc\\.Num|Rescaled0\\.Num)$", "", v)

    # If this is a .Num, check if a .Text counterpart exists with < 10 levels
    if (grepl("\\.Num$", v) && !grepl("\\.Score\\.Num$", v)) {
      text_var <- paste0(stem, ".Text")
      if (text_var %in% names(dat)) {
        n_levels <- length(unique(na.omit(dat[[text_var]])))
        if (n_levels < 10) next  # skip this .Num — .Text will cover it
      }
    }
    result <- c(result, v)
  }
  result
}
```

---

## Quarto Document Header

Always use this exact YAML header (adjust `title:` and formats as needed):

```yaml
---
title: "Descriptive Statistics — [Study Name]"
execute:
  echo: false
  cache: false
format:
  html:
    embed-resources: true
    code-summary: "Show the code"
    grid:
      body-width: 2000px
      sidebar-width: 200px
      margin-width: 200px
    code-tools:
      source: true
      toggle: false
      caption: none
editor:
  mode: source
toc: true
toc-depth: 5
---
```

- `echo: false` keeps the report clean; the source is still accessible via the code-tools button.
- `embed-resources: true` makes the HTML fully portable (no external dependencies).
- Wide body width (2000px) accommodates large tables and side-by-side figures.

---

## Setup Chunk (Hidden)

The first chunk is always `#| include: false`. It loads libraries, sources the custom summary function, loads the data, and runs auto-detection. Use `bannerCommenter` section banners for major code divisions.

```r
#| include: false
#| message: false
#| warning: false

############################################################################
###                           SETUP                                      ###
############################################################################

library(tidyverse)
library(bannerCommenter)
library(gt)
library(gtExtras)
library(DataExplorer)
library(corrplot)
library(performance)
library(reactable)
library(htmltools)
# Conditionally load based on analysis type:
# library(bootnet)        # psychometric network analysis
# library(psychonetrics)  # GGM pruning/model search
# library(qgraph)         # network plots
# library(nFactors)       # parallel analysis / scree
# library(psych)          # Cronbach's alpha
# library(arsenal)        # pre-post paired comparisons
# library(ggpubr)         # publication-quality ggplots
# library(naniar)         # missing data patterns
# library(PerformanceAnalytics) # scatter-correlation matrix

# Custom gt_summarytools() — mirrors summarytools::dfSummary() as a gt table
source("references/gt_summarytools.R")  # Bundled with this skill

##################################################################
##            Bivariate association helper function              ##
##################################################################

# Tests associations between predictors and a continuous outcome.
# Continuous predictors → Spearman correlation; categorical predictors →
# Kruskal-Wallis or ANOVA (user's choice via cat_test argument).
test_associations <- function(data, outcome, predictors,
                              cat_test = c("kruskal", "anova")) {

  cat_test <- match.arg(cat_test)

  results <- purrr::map_dfr(predictors, function(predictor) {

    if (is.numeric(data[[predictor]])) {
      # Spearman correlation for continuous predictor
      test_result <- cor.test(
        data[[outcome]],
        data[[predictor]],
        alternative = "two.sided",
        method      = "spearman",
        exact       = FALSE
      )

      tibble::tibble(
        Predictor    = predictor,
        Test         = "Spearman Correlation",
        Statistic    = round(test_result$statistic, 3),
        p_value      = test_result$p.value,
        Effect_Size  = round(test_result$estimate, 3),
        Effect_Label = "rho",
        Groups       = NA_character_
      )

    } else {

      formula <- as.formula(paste(outcome, "~", predictor))

      if (cat_test == "kruskal") {
        test_result <- kruskal.test(formula, data = data)
        test_name   <- "Kruskal-Wallis"
        statistic   <- round(test_result$statistic, 3)
        p_val       <- test_result$p.value
        # Epsilon-squared effect size: H / ((n^2 - 1) / (n + 1))
        n_obs       <- sum(!is.na(data[[outcome]]) & !is.na(data[[predictor]]))
        k_groups    <- length(unique(na.omit(data[[predictor]])))
        effect_size <- round(test_result$statistic / ((n_obs^2 - 1) / (n_obs + 1)), 3)
        effect_lab  <- "epsilon_sq"

      } else {
        test_result <- aov(formula, data = data)
        f_summary   <- summary(test_result)[[1]]
        test_name   <- "One-Way ANOVA"
        statistic   <- round(f_summary[["F value"]][[1]], 3)
        p_val       <- f_summary[["Pr(>F)"]][[1]]
        # Eta-squared: SS_between / SS_total
        effect_size <- round(f_summary[["Sum Sq"]][[1]] / sum(f_summary[["Sum Sq"]]), 3)
        effect_lab  <- "eta_sq"
      }

      # Group summary: median for Kruskal-Wallis, mean for ANOVA
      group_summary <- data |>
        dplyr::group_by(dplyr::across(dplyr::all_of(predictor))) |>
        dplyr::summarise(
          n      = sum(!is.na(.data[[outcome]])),
          centre = if (cat_test == "kruskal") {
            median(.data[[outcome]], na.rm = TRUE)
          } else {
            mean(.data[[outcome]], na.rm = TRUE)
          },
          .groups = "drop"
        )

      tibble::tibble(
        Predictor    = predictor,
        Test         = test_name,
        Statistic    = statistic,
        p_value      = p_val,
        Effect_Size  = effect_size,
        Effect_Label = effect_lab,
        Groups       = paste(
          paste0(group_summary[[predictor]], " (n=", group_summary$n,
                 ", ", ifelse(cat_test == "kruskal", "Mdn", "M"), "=",
                 round(group_summary$centre, 2), ")"),
          collapse = "; "
        )
      )
    }
  })

  return(results)
}

##################################################################
##                     Read the data into R                     ##
##################################################################

load(file = "[PATH_TO_DATA]")
# Result: [DATASET_OBJECT_NAME]

##################################################################
##                    Auto-detect features                      ##
##################################################################

# [paste the detect_var_types / detect_prepost_pairs / detect_scales functions here]
var_types    <- detect_var_types(dataset_name)
prepost_pairs <- detect_prepost_pairs(dataset_name)
scale_groups <- detect_scales(dataset_name, var_types)
```

**Key note on the custom function**: `gt_summarytools()` is a local function at the path above. Always pipe its output through `gt_theme_538()`, then through `as_raw_html()`. Wrap all calls in the `safe_gts()` helper (defined below) — it handles missing columns, all-NA numerics, and the `as_raw_html()` step so individual chunks never need to add it manually.

The canonical `safe_gts()` definition to include in every report's setup chunk:

```r
# Safe wrapper for gt_summarytools():
# 1. Returns NULL gracefully if the data frame has 0 columns.
# 2. Drops numeric columns that are entirely NA or constant (zero variance)
#    before calling gt_summarytools — those cause a bandwidth crash
#    (`if (bw > 0 && !is.infinite(bw))` fails when bw is NA or 0).
# 3. Pipes through gt_theme_538() |> as_raw_html() so every caller
#    automatically gets a self-contained HTML string — no manual wrapping needed.
safe_gts <- function(data) {
  if (!is.data.frame(data) || ncol(data) == 0L) {
    cat('NOTE: No variables from this group were found in the current dataset.',
        '\n    Check that the data preparation script has been re-run.\n')
    return(invisible(NULL))
  }

  # Drop numeric columns that are all-NA or constant (var = 0)
  bad_num <- sapply(names(data), function(v) {
    x <- data[[v]]
    if (!is.numeric(x)) return(FALSE)
    vals <- x[!is.na(x)]
    length(vals) == 0L || var(vals) == 0
  })

  if (any(bad_num)) {
    cat('NOTE: The following numeric column(s) are all-NA or constant and have been',
        'skipped to avoid a density-plot error:\n  ',
        paste(names(data)[bad_num], collapse = ', '), '\n')
    data <- data[, !bad_num, drop = FALSE]
  }

  if (ncol(data) == 0L) {
    cat('NOTE: No displayable variables remain after removing all-NA / constant columns.\n')
    return(invisible(NULL))
  }

  tryCatch(
    data |> gt_summarytools() |> gt_theme_538() |> as_raw_html(),
    error = function(e) {
      cat('WARNING: gt_summarytools error:', conditionMessage(e), '\n')
      invisible(NULL)
    }
  )
}
```

---

## Report Sections

Include sections in this order, omitting any that are not applicable. Narrative should be **concise** — 1–2 short sentences per section, not multi-paragraph interpretations. State what the data shows; don't over-explain or editorialize.

### 1. Setup Notes

Brief bullet list at the top of the rendered document:
- What dataset is being analyzed
- Any subsetting or filtering applied
- Any important caveats (e.g., variables excluded, known data issues)
- Random seed (if any randomized procedure is used): `set.seed(YYYYMMDD)`

### 2. Missing Data Analysis

Always include this. It surfaces data quality issues early. Cover both **extent** and **patterns**.

Open the section with a one-sentence introduction (first time only): *"Missing values are summarised below; variables with >10% missingness warrant attention prior to analysis."*

**Extent** — which variables have missing values and how much. Always scope to `all_analysis_vars` (not the full dataset). Compute figure dimensions dynamically in a hidden chunk before the plot chunk, then inject via `!expr`:

```r
#| include: false

# Dynamic figure sizing for missing data plot
n_analysis_vars <- length(all_analysis_vars)
fig_h_missing  <- max(6,  ceiling(n_analysis_vars * 0.35))
fig_w_missing  <- max(8,  min(14, ceiling(n_analysis_vars * 0.12)))
```

```r
#| fig-height: !expr fig_h_missing
#| fig-width:  !expr fig_w_missing
#| warning: false

DataExplorer::plot_missing(
  dataset_name |> dplyr::select(dplyr::any_of(all_analysis_vars))
)
```

**Patterns** — whether missingness is systematic or random. Use upset plots to show co-occurrence of missing values across variables. Apply the same `any_of(all_analysis_vars)` scoping:

```r
#| fig-height: 8
#| fig-width: 12
#| warning: false

library(naniar)
vars_with_na <- all_analysis_vars[
  sapply(all_analysis_vars, function(v) sum(is.na(dataset_name[[v]]))) > 0
]
if (length(vars_with_na) >= 2) {
  naniar::gg_miss_upset(
    dataset_name |> dplyr::select(dplyr::all_of(vars_with_na)),
    nsets = min(10, length(vars_with_na))
  )
}
```

Narrative (after the plots): briefly note which variables have substantial missingness (>10–20%) and whether missingness appears systematic (concentrated in specific combinations) or scattered.

### 3. Univariate Descriptives

Open the section with a one-sentence introduction (first time only): *"Each variable is summarised with its distribution, frequency counts (for categorical), and descriptive statistics (for numeric); inline bar charts show the shape at a glance."*

**Rule: one questionnaire section = one `##` heading — never merge sections:**

Every questionnaire section maps to exactly one `## Section X: [Name]` heading in the report. Never combine two or more questionnaire sections under a single heading (e.g., `## Sections M–N: Lifestyle & Physical Activity`), even when the sections feel thematically related. Each section must stand alone with its own heading, narrative, and `### Items` / `### Composite Score` subsections.

| ❌ Wrong — merged | ✅ Correct — separate |
|---|---|
| `## Sections M–N: Lifestyle & Physical Activity` (single block with smoking, alcohol, and IPAQ all together) | `## Section M: Lifestyle — Smoking & Alcohol` followed by `## Section N: Physical Activity (IPAQ)` each with their own subsections |

**Rule: all component variables must be explicitly listed and displayed — no omissions:**

When a questionnaire section collects multiple raw items (e.g., IPAQ collects days, hours, and minutes for vigorous, moderate, and light activity), all of those items must appear in the `### Items` subsection. Never omit item-level variables simply because the composite score is more familiar or the items seem granular. If a variable was collected as part of the questionnaire, it belongs in the `### Items` table.

Define a separate `_item_vars` vector for the raw items and a separate `_comp_vars` vector for composites. Both must be included in `all_analysis_vars` and the `select_preferred_variant` loop.

**Checklist before finalising any section:**
- [ ] Does this section have its own `## Section X` heading (not merged with another)?
- [ ] Are ALL items collected in this section listed in `_item_vars`?
- [ ] Is there a `### Items` chunk using `_item_vars`?
- [ ] Is there a `### Composite Score` chunk (if a composite exists)?

**Components-first, composites-second rule — mandatory for every instrument section:**

Every instrument or questionnaire section in the Univariate Descriptives must follow this two-part structure, without exception:

1. **Component / item-level variables first** — all raw items, screening items, or sub-domain scores that feed into the composite.
2. **Composite / summary score second** — the derived total, category, or index.

#### Mandatory subsection header names

Use **exactly** these two header names at the `###` level. Do not invent synonyms.

| Subsection | Mandatory header | What belongs here |
|---|---|---|
| Component variables | `### Items` | Raw questionnaire items, screening items, domain sub-scores, binary flags that are inputs to a composite |
| Composite variable | `### Composite Score` | Derived totals, category labels, risk classifications |

**Exceptions — when a qualifier is required:** If a single section covers two distinct rater types or time points, append the qualifier in parentheses:
- `### Items (Self-Rated)` / `### Composite Score (Self-Rated)`
- `### Composite Score (Staff-Rated)`

These are the **only** permitted variants. All other synonyms — `### Dimension Items`, `### Summary Scores`, `### Subscale Scores`, `### Item-Level Components`, `### Screening Items`, `### Domain Scores (Derived)`, `### Diagnostic Component Flags` — are **non-standard and must not be used**.

**Nested sections (H3 instrument → H4 subsections):** When a main section (H2) contains multiple named instruments (e.g., `### Attrition Risk Phenotype` at H3), use H4 for the subsections:
- `#### Items`
- `#### Composite Score`

**This rule applies even when:**
- The composite is well-known and the items feel obvious (e.g., CLS, CHURN, NPS-E)
- The section has only one composite variable
- The items are binary Yes/No or Unchecked/Checked flags

**A section that shows only the composite — with no item-level breakdown — is incomplete.** Before finalising any section, check:

- [ ] Does every instrument have a `### Items` subsection?
- [ ] Are all item variables (component, screening, or sub-domain) listed in the items subsection?
- [ ] Is `### Composite Score` placed **after** `### Items`?
- [ ] Is `dplyr::any_of()` used in every chunk so the section renders even if some variables are absent?

**Example of a fully compliant section:**

```markdown
## Section D: Customer Loyalty Score

Brief introductory sentence about the instrument.

### Items (Self-Rated)

Respondents answer 10 Yes/No activity/preference items; algorithm derives CLS category.

` ` `{r}
#| warning: false

cfs_self_exist <- intersect(cls_self_comp_vars, names(dat))
dat |> dplyr::select(dplyr::all_of(cfs_self_exist)) |> safe_gts()
` ` `

### Composite Score (Self-Rated)

` ` `{r}
#| warning: false

dat |> dplyr::select(dplyr::any_of("CLS_Self.Text")) |> safe_gts()
` ` `

### Composite Score (Staff-Rated)

Staff rated loyalty using the full 9-point CLS.

` ` `{r}
#| warning: false

dat |> dplyr::select(dplyr::any_of("CLS_Staff.Text")) |> safe_gts()
` ` `
```

> **Note:** `safe_gts()` already calls `as_raw_html()` internally (see the canonical definition in the Setup Chunk section). Do **not** append `|> as_raw_html()` or `%>% as_raw_html()` at the call site — it is redundant and will cause a double-conversion error.

**`.Text` > `.Num` > `.Score.Num` priority rule** — the single most important display convention:

> For any underlying variable, always display the most human-readable variant available:
> 1. **`.Text` first** — labelled factor showing the actual response (e.g., "Yes", "No", "Often")
> 2. **`.Num` second** — numeric code, only when no `.Text` counterpart exists
> 3. **`.Score.Num` last** — risk/recoded score, only when neither `.Text` nor `.Num` exists for that stem

**Why `.Text` takes priority over `.Score.Num`:** A `.Score.Num` variable is a *derived* recoding of the participant's response (e.g., `CSI_Recommend.Score.Num` = 0 or 1 based on a direction-aware rule). The `.Text` variant (`CSI_Recommend.Text` = "Yes" or "No") shows what the participant actually said. For the `### Items` subsection, the original response is always more informative than the risk recode. The `.Score.Num` values underpin composite totals and are documented in the `### Composite Score` subsection narrative — they do not need to appear in the items table.

Apply this rule **once in the setup chunk** using a helper function:

```r
# Priority: .Text > .Num > .Score.Num
# For any stem that has .Text, drop both .Num and .Score.Num from the display list.
# Compound suffixes (.Rescaled0.Num, .Ori_Calc.Num) are never dropped.
select_preferred_variant <- function(vars, dat) {
  result <- character(0)
  for (v in vars) {
    stem <- sub("\\.(Text|Num|Score\\.Num|Rescaled0\\.Num|Ori_Calc\\.Num)$", "", v)
    text_var <- paste0(stem, ".Text")

    # Drop plain .Num when .Text exists with < 10 levels
    if (grepl("\\.Num$", v) &&
        !grepl("\\.Score\\.Num$|\\.Rescaled0\\.Num$|\\.Ori_Calc\\.Num$", v)) {
      if (text_var %in% names(dat) &&
          length(unique(na.omit(dat[[text_var]]))) < 10) {
        next  # skip .Num — .Text covers it
      }
    }

    # Drop .Score.Num when .Text exists for the same stem
    if (grepl("\\.Score\\.Num$", v)) {
      if (text_var %in% names(dat)) {
        next  # skip .Score.Num — .Text shows the actual response
      }
    }

    result <- c(result, v)
  }
  result
}
```


Then, after every variable vector is defined, apply it:

```r
for (.vl in c("demo_vars", "retention_vars", "attrition_comp_vars",
              # ... all other variable vector names ...
              "issue_vars", "issue_comp_vars")) {
  assign(.vl, select_preferred_variant(get(.vl), dataset_name))
}
rm(.vl)
```

This ensures every named variable list automatically uses `.Text` where available, without any manual per-chunk selection logic. For **inline** `dplyr::any_of(c(...))` calls (e.g., composite score subsections), **manually choose the correct variant** — do NOT include both `.Text` and `.Num` for the same base variable name.

**Rule: item variables and composite variables must be in separate named vectors**

Never place item-level (component) variables and composite variables in the same vector. A combined vector forces both to appear in the same `safe_gts()` chunk, making it impossible to put them in distinct `### Items` and `### Composite Score` subsections without duplication or restructuring.

| ❌ Wrong — mixed vector | ✅ Correct — split vectors |
|---|---|
| `fatigue_vars <- c("Fatigue_Effort.Text", "Fatigue_Motivation.Text", "Fatigue_Total.Num", "Fatigue_Churn.Text")` | `fatigue_item_vars <- c("Fatigue_Effort.Text", "Fatigue_Motivation.Text")` and `fatigue_comp_vars <- c("Fatigue_Total.Num", "Fatigue_Churn.Text")` |

**Naming convention for split vectors:**

| Role | Suffix | Example |
|---|---|---|
| Item-level (components) | `_item_vars` | `fatigue_item_vars`, `cei_item_vars` |
| Composite (totals, categories, risk flags) | `_comp_vars` or `_vars` | `fatigue_comp_vars`, `cei_vars` |

Apply this split at the variable definition stage (in the setup chunk), not at the chunk level. Both vectors must be included in `all_analysis_vars` and in the `select_preferred_variant` loop.


**Remaining display rules within each instrument group**:
- Use `.Text` for binary and ordinal categorical variables (factor labels are more readable than numeric codes)
- Use `.Num` for continuous measurements, composite totals (when no `.Text` category label exists), and utility indices
- `.Score.Num` risk-score items (e.g., `CSI_Recommend.Score.Num`) may be displayed alongside `.Text` in the instrument's items subsection — they represent a different dimension (the risk flag vs. the response label)

For each instrument group:

```r
#| warning: false

dataset_name |>
  dplyr::select(dplyr::any_of(instrument_vars)) |>
  safe_gts()
```

- `safe_gts()` handles `gt_summarytools() |> gt_theme_538() |> as_raw_html()` internally — never add `as_raw_html()` at the call site.
- Keep each chunk focused on one instrument; this makes the TOC navigable.
- Use `dplyr::any_of()` (not `all_of()`) so the chunk runs even if some variables are absent from the current dataset version.

### 4. Pairwise Correlations

Include when there are ≥3 numeric/ordinal variables of interest. Use **Spearman** correlation by default — it is robust for non-normal distributions and ordered categorical data.

Open the section with a one-sentence introduction (first time only): *"Spearman correlations are reported for key numeric outcomes; non-significant pairs (p ≥ 0.05) are blanked in the static plot, and the interactive heatmap allows variable-group filtering."*

#### Variable Selection (Three-Tier Priority)

When building `corr_vars`, draw from these tiers in priority order. Cap total at **20 variables**:

1. **Composite numeric outcomes** — total/summary score for each instrument (e.g., `Attrition_Total.Num`, `CHURN_Total.Num`, `UXB_Total.Num`, `CE_Total.Num`, `NPSE_Total.Num`, `CSI_Total.Num`, `BDI_Total.Num`, `CEI_Total.Num`, `DFI_Total.Num`, `SCI_Total.Num`)
2. **Key non-composite numeric outcomes** — continuous measurements not folded into a composite (e.g., `Avg_Session.Num`, `Response_Time_Best.Num`, `ARR_Score.Num`, `PSI_VAS.Num`, `LTV.Num`, `Income.Num`)
3. **Key numeric demographics** — e.g., `Age.Num`, `Issue_Count.Num`

After defining `corr_vars`, always add a comment block listing any candidate variables that were excluded:

```r
# corr_vars — defined in priority order; capped at 20
corr_vars <- c(
  # Tier 1: composite outcomes
  "Attrition_Total.Num", "CHURN_Total.Num", "UXB_Total.Num", "CE_Total.Num",
  "NPSE_Total.Num", "CSI_Total.Num", "BDI_Total.Num", "CEI_Total.Num",
  "DFI_Total.Num", "SCI_Total.Num",
  # Tier 2: key non-composite numeric outcomes
  "Avg_Session.Num", "Response_Time_Best.Num", "ARR_Score.Num",
  "PSI_VAS.Num", "LTV.Num", "Income.Num",
  # Tier 3: key demographics
  "Age.Num", "Issue_Count.Num"
)
# NOTE: The following candidates were excluded due to the 20-variable cap:
# CLS_Staff.Num (ordinal, captured conceptually by Attrition/CHURN),
# NPS_Extended_Total.Num (redundant with NPSE + ARR),
# Revenue_Adj.Num (redundant with ARR),
# DAU_Total.Num (activity covariate; skewed distribution)
corr_vars <- intersect(corr_vars, names(dataset_name))
```

#### A. Interactive Plotly Heatmap (Preferred)

Precompute the full correlation matrix for `corr_vars`, then render a styled `plotly` heatmap with group-toggle buttons (no Shiny required — fully embedded). The `updatemenus` buttons let the reader switch between predefined variable groups:

```r
#| warning: false
#| message: false

library(plotly)

# --- Precompute correlation + p-value matrices ---
corr_dat   <- dataset_name |> dplyr::select(dplyr::all_of(corr_vars))
corr_mat   <- cor(corr_dat, use = "pairwise.complete.obs", method = "spearman")
corr_p_mat <- corrplot::cor.mtest(corr_dat, conf.level = 0.95)$p

# Mask non-significant pairs (p >= 0.05) with NA for display
corr_display <- corr_mat
corr_display[corr_p_mat >= 0.05] <- NA

# --- Define variable groups for toggle buttons ---
groups <- list(
  "All Key Outcomes"    = corr_vars,
  "Retention Composites"  = intersect(c("Attrition_Total.Num", "CHURN_Total.Num",
                                       "UXB_Total.Num", "CE_Total.Num", "CLS_Staff.Num"),
                                     corr_vars),
  "Digital Capability" = intersect(c("DFI_Total.Num", "SCI_Total.Num",
                                       "Avg_Session.Num", "Response_Time_Best.Num",
                                       "ARR_Score.Num", "NPSE_Total.Num"),
                                     corr_vars),
  "Satisfaction + Brand"        = intersect(c("CSI_Total.Num", "BDI_Total.Num",
                                       "PSI_VAS.Num", "CEI_Total.Num"),
                                     corr_vars)
)

# --- Build plotly buttons ---
build_button <- function(grp_name, grp_vars, all_vars) {
  idx  <- which(all_vars %in% grp_vars) - 1L   # 0-indexed for JS
  mat  <- corr_mat[grp_vars, grp_vars]
  p_m  <- corr_p_mat[grp_vars, grp_vars]
  mat[p_m >= 0.05] <- NA
  list(
    method = "restyle",
    label  = grp_name,
    args   = list(list(
      z    = list(as.list(as.data.frame(mat))),
      x    = list(grp_vars),
      y    = list(grp_vars)
    ))
  )
}
buttons <- purrr::imap(groups, ~ build_button(.y, .x, corr_vars))

# --- Render heatmap ---
plot_ly(
  x         = corr_vars,
  y         = corr_vars,
  z         = corr_mat,
  type      = "heatmap",
  colorscale = list(
    list(0, "#d73027"), list(0.5, "#f7f7f7"), list(1, "#4575b4")
  ),
  zmin = -1, zmax = 1,
  hovertemplate = paste0(
    "<b>%{y}</b> vs <b>%{x}</b><br>",
    "rho = %{z:.3f}<extra></extra>"
  ),
  colorbar = list(title = "Spearman \u03c1")
) |>
  layout(
    title = list(
      text = "<b>Spearman Correlation Matrix</b><br><sup>Significant pairs only (p < 0.05); grey = not significant</sup>",
      font = list(size = 15)
    ),
    xaxis = list(tickangle = -35, tickfont = list(size = 10)),
    yaxis = list(tickfont  = list(size = 10)),
    updatemenus = list(list(
      type       = "buttons",
      direction  = "right",
      x = 0, xanchor = "left",
      y = 1.12, yanchor = "top",
      bgcolor    = "#f0f0f0",
      bordercolor = "#cccccc",
      buttons    = buttons
    )),
    margin = list(l = 150, b = 150)
  ) |>
  config(displayModeBar = FALSE)
```

#### B. Static Corrplot

Include in addition to the interactive heatmap — useful for print and PDF exports:

```r
#| fig-width: 14
#| fig-height: 14
#| fig-align: 'center'
#| message: false
#| warning: false

corr_p <- corrplot::cor.mtest(mat = corr_dat, conf.level = 0.95)
corrplot::corrplot(
  corr = corr_mat,
  p.mat = corr_p$p,
  sig.level = 0.05,
  insig = "blank",
  addCoef.col = "black",
  number.cex = 0.8,
  method = "circle",
  tl.cex = 0.85,
  tl.srt = 30,
  type = "lower",
  diag = FALSE,
  order = "hclust"
)
```

#### C. Scatter-Correlation Matrix (Key Outcomes Subset)

Cap at ≤12 of the most important composite outcomes for readability:

```r
#| fig-width: 16
#| fig-height: 16
#| fig-align: 'center'
#| message: false
#| warning: false

library(PerformanceAnalytics)
key_corr_vars <- head(corr_vars, 12)   # or specify manually
PerformanceAnalytics::chart.Correlation(
  R = dataset_name |> dplyr::select(dplyr::all_of(key_corr_vars)),
  histogram = TRUE,
  pch = 19,
  method = "spearman"
)
```

### 5. Bivariate Association Analysis

Include when there is a **continuous outcome** and a set of **predictor variables** (mix of continuous and categorical). This section tests each predictor's association with the outcome individually, using the appropriate test based on variable type. It complements the correlation matrix by handling mixed-type predictors and providing formal test statistics with effect sizes.

The `test_associations()` function (defined in the setup chunk) handles test selection automatically:
- **Continuous predictor** → Spearman correlation (robust to non-normality)
- **Categorical predictor** → Kruskal-Wallis (default, non-parametric) or one-way ANOVA (if normality is reasonable)

**Running the tests:**

```r
#| include: false

association_results <- test_associations(
  data       = dataset_name,
  outcome    = "outcome_variable",
  predictors = c("predictor1", "predictor2", "predictor3"),
  cat_test   = "kruskal"   # or "anova"
)
```

The user specifies:
- `outcome` — a single continuous variable name
- `predictors` — character vector of predictor variable names (can be a mix of numeric and factor/character)
- `cat_test` — `"kruskal"` (default; non-parametric) or `"anova"` (parametric)

**Displaying results as a gt table:**

The table includes a `predictor_labels` named vector for human-readable labels. Construct this based on the dataset — map raw variable names to display names. Use the defensive `mutate()` flag approach for conditional `tab_style()` (see Defensive Coding Patterns).

```r
#| warning: false

# Map variable names to display labels
predictor_labels <- c(
  "predictor1" = "Predictor 1 Label",
  "predictor2" = "Predictor 2 Label",
  "predictor3" = "Predictor 3 Label"
)

association_results |>
  dplyr::mutate(
    Predictor = dplyr::if_else(
      Predictor %in% names(predictor_labels),
      predictor_labels[Predictor],
      Predictor
    ),
    p_value_formatted = dplyr::case_when(
      p_value < 0.001 ~ "< 0.001***",
      p_value < 0.01  ~ paste0(format(round(p_value, 3), nsmall = 3), "**"),
      p_value < 0.05  ~ paste0(format(round(p_value, 3), nsmall = 3), "*"),
      TRUE            ~ format(round(p_value, 3), nsmall = 3)
    ),
    Effect = paste0(Effect_Label, " = ", Effect_Size),
    is_sig = p_value < 0.05
  ) |>
  gt::gt() |>
  gt::cols_hide(columns = c(p_value, Effect_Size, Effect_Label, is_sig)) |>
  gt::tab_header(
    title    = gt::md("**Association Tests: [Outcome Variable Name]**"),
    subtitle = paste0(
      ifelse(any(association_results$Test != "Spearman Correlation"),
             paste0(unique(association_results$Test[association_results$Test != "Spearman Correlation"]),
                    " for categorical predictors and "),
             ""),
      "Spearman correlation for numerical predictors"
    )
  ) |>
  gt::cols_label(
    Predictor         = gt::md("**Predictor Variable**"),
    Test              = gt::md("**Statistical Test**"),
    Statistic         = gt::md("**Test Statistic**"),
    Effect            = gt::md("**Effect Size**"),
    p_value_formatted = gt::md("**p-value**"),
    Groups            = gt::md("**Group Summary**")
  ) |>
  gt::tab_style(
    style     = gt::cell_fill(color = "#FFF3CD"),
    locations = gt::cells_body(rows = is_sig)
  ) |>
  gt::tab_style(
    style     = gt::cell_text(weight = "bold"),
    locations = gt::cells_body(
      columns = c(Predictor, p_value_formatted),
      rows    = is_sig
    )
  ) |>
  gt::tab_footnote(
    footnote  = "* p < 0.05, ** p < 0.01, *** p < 0.001",
    locations = gt::cells_column_labels(columns = p_value_formatted)
  ) |>
  gt::tab_footnote(
    footnote  = "Significant results (p < 0.05) are highlighted in yellow",
    locations = gt::cells_title(groups = "subtitle")
  ) |>
  gt::tab_footnote(
    footnote  = "rho = Spearman correlation; eta_sq = eta-squared (ANOVA); epsilon_sq = epsilon-squared (Kruskal-Wallis)",
    locations = gt::cells_column_labels(columns = Effect)
  ) |>
  gt::cols_hide(columns = Groups) |>   # unhide if group-level detail is wanted
  gt::tab_options(
    table.font.size            = gt::px(13),
    heading.title.font.size    = gt::px(16),
    heading.subtitle.font.size = gt::px(12),
    column_labels.font.weight  = "bold"
  ) |>
  gtExtras::gt_theme_538()
```

**Key design decisions:**
- The `is_sig` flag column is used for conditional styling instead of inline `rows = p_value < 0.05` in `tab_style()`, which avoids version-dependent failures (see Defensive Coding Patterns).
- Effect sizes are always reported alongside p-values: **rho** for Spearman, **eta-squared** for ANOVA (SS_between / SS_total), **epsilon-squared** for Kruskal-Wallis (H / ((n²−1)/(n+1))).
- The `Groups` column is hidden by default but can be unhidden if the user wants to see per-group sample sizes and central tendency (median for Kruskal-Wallis, mean for ANOVA).
- Predictor labels are mapped via a named vector for readability — always construct this from the actual variable names in the dataset.

**When to use which test:**
- Use `cat_test = "kruskal"` (default) when the outcome is skewed, ordinal-ish, or the sample size is small — this is the safer default.
- Use `cat_test = "anova"` when the outcome is approximately normally distributed within groups and group sizes are reasonably balanced.

### 6. Psychometric Network Analysis

Include when the dataset contains a multi-item scale (≥5 Likert items measuring a latent construct). GGM estimation treats data as continuous and is robust for ordered categorical data; rank-transforming before fitting (equivalent to Spearman input) handles non-normality (Isvoranu & Epskamp, 2021).

**Helper function** — define `stars.pval()` in the setup chunk:
```r
stars.pval <- function(x) {
  stars <- c("***", "**", "*", "+", "")
  var <- c(0, 0.001, 0.01, 0.05, 0.10, 1)
  i <- findInterval(x, var, left.open = TRUE, rightmost.closed = TRUE)
  stars[i]
}
```

The network analysis follows a three-step workflow. **Use `plot()` on bootnet objects** for all network visualizations (not `qgraph::qgraph(net$graph, ...)`). The only exception is psychonetrics models, which require `qgraph::qgraph()` on the omega matrix because they don't return bootnet objects. Do NOT add custom node/construct coloring — use the default `"colorblind"` theme.

**Step 1 — Saturated network** (standalone plot)
```r
#| fig-width: 9
#| fig-height: 6
#| fig-align: 'center'
library(bootnet)
library(qgraph)

net_saturated <- bootnet::estimateNetwork(
  data = scale_dat,
  default = "pcor",
  corMethod = "spearman"
)
plot(net_saturated, label.cex = 4)
```

Add a brief note explaining this is the unregularized partial correlation network.

**Step 2 — Compare model selection strategies** (4 panels in one figure)

```r
#| fig-width: 19
#| fig-height: 6
par(mfrow = c(1, 4))

# Thresholding (α = 0.05)
net_thresh <- estimateNetwork(scale_dat, default = "pcor",
  corMethod = "spearman", threshold = "sig", alpha = 0.05)
plot(net_thresh, label.cex = 4, title = "Thresholding (p < .05)", title.cex = 1.5)

# Pruning (psychonetrics)
library(psychonetrics)
scale_dat_rank <- as.data.frame(scale(bootnet::rank_transformation(scale_dat)))
net_prune <- ggm(data = scale_dat_rank, omega = "full") |>
  runmodel() |> prune(alpha = 0.05)
qgraph(getmatrix(net_prune, "omega"), layout = "spring",
  theme = "colorblind", labels = colnames(scale_dat), label.cex = 5,
  title = "Pruning (psychonetrics)", title.cex = 1.5)

# Model search (BIC)
net_search <- ggm(data = scale_dat_rank, omega = "full") |>
  runmodel() |> prune(alpha = 0.05) |> modelsearch(criterion = "bic")
qgraph(getmatrix(net_search, "omega"), layout = "spring",
  theme = "colorblind", labels = colnames(scale_dat), label.cex = 5,
  title = "Model Search (BIC)", title.cex = 1.5)

# EBICglasso (regularized; preferred at N < 300)
net_ebic <- estimateNetwork(scale_dat, default = "EBICglasso",
  corMethod = "spearman", tuning = 0.5)
plot(net_ebic, label.cex = 4, title = "EBICglasso (γ = 0.5)", title.cex = 1.5)
```

Add a concise interpretive note after this figure explaining what edge properties mean and how the four strategies differ:

> Edge thickness reflects the strength of the partial correlation between two items after controlling for all others. Green = positive; red = negative. **Thresholding** retains only significant edges (p < .05). **Pruning** iteratively removes non-significant edges from a saturated model. **Model search** extends pruning by re-testing removed edges, optimising BIC. **EBICglasso** applies a LASSO penalty that shrinks weak edges to zero — preferred at N < ~500 for a sparse, generalisable structure.

**Step 3 — Final EBICglasso network** (standalone plot, re-estimated)

```r
#| fig-width: 9
#| fig-height: 6
#| fig-align: 'center'
final_net <- estimateNetwork(scale_dat, default = "EBICglasso",
  corMethod = "spearman", tuning = 0.5)
plot(final_net, label.cex = 4)
```

This is the primary result — show it as a standalone figure with appropriate sizing.

**Step 4 — Subgroup comparison** (if a grouping variable exists)

Estimate separate EBICglasso networks per group, compute a shared layout with `averageLayout()`, then plot side-by-side using `plot()` on bootnet objects with the shared layout:

```r
#| fig-width: 19
#| fig-height: 6

# Estimate per-group networks
group_nets <- list()
for (grp in group_levels) {
  grp_dat <- grouped_dat |>
    dplyr::filter(.data[[group_var]] == grp) |>
    dplyr::select(all_of(scale_items))
  group_nets[[grp]] <- estimateNetwork(grp_dat,
    default = "EBICglasso", corMethod = "spearman", tuning = 0.5)
}

# Shared layout for visual comparability
Layout <- do.call(averageLayout, group_nets)

# Side-by-side plots
par(mfrow = c(1, length(group_levels)))
for (grp in group_levels) {
  plot(group_nets[[grp]], layout = Layout, label.cex = 4,
    title = paste0(grp, " (n = ", nrow(subgroup_dats[[grp]]), ")"),
    title.cex = 2)
}
```

The key detail is to use `plot()` on the bootnet object with `layout = Layout` — NOT `qgraph::qgraph(net$graph, ...)`. The `plot()` method handles edge weight scaling correctly via the bootnet wrapper.

**Advanced extensions** (include as commented-out code at the end):
```r
# Bootstrap stability (uncomment for publication — takes ~30 min):
# boot_result <- bootnet(final_net, nBoots = 1000, type = "case", nCores = 4)
# plot(boot_result, statistics = "strength")

# Network Comparison Test between groups (uncomment if needed):
# library(NetworkComparisonTest)
# nct <- NCT(group1_dat, group2_dat, it = 1000, test.edges = TRUE)
```

**Important**: Do NOT include centrality tables/plots, Cronbach's alpha, or edge weight tables in the psychometric network section. Keep the focus on the network visualizations. If the user explicitly asks for centrality or reliability analysis, include them as separate sections after the network analysis.

### 7. Factor Analysis

Include when multi-item scales are present and factor structure is not already established.

**Step 1 — Determine number of factors** (Horn's parallel analysis + Scree plot)
```r
library(nFactors)

scale_dat_clean <- scale_dat |> tidyr::drop_na()
ev <- eigen(cor(scale_dat_clean))
ap <- nFactors::parallel(subject = nrow(scale_dat_clean),
  var = ncol(scale_dat_clean), rep = 100, cent = 0.05)
nS <- nScree(x = ev$values, aparallel = ap$eigen$qevpea)
plotnScree(nS, main = "Scree Plot & Parallel Analysis")
```

**Step 2 — Fit factor model** (varimax rotation, report loadings ≥ 0.4)
```r
fit <- factanal(scale_dat_clean, factors = N_FACTORS, rotation = "varimax")
print(fit$loadings, digits = 1, cutoff = 0.4, sort = TRUE)
```

**Step 3 — Cronbach's alpha** for each proposed factor (use `safe_alpha()` defined above)

### 8. Outlier Detection

Always include for continuous business/outcome variables.

**Univariate** — robust Z-score (MAD-based) with threshold 3.291 (≈ p < 0.001 under normality):

```r
#| include: false

outlier_result <- performance::check_outliers(
  x = dataset_name |> dplyr::select(where(is.numeric)),
  method = "zscore_robust",
  ID = "ID_COLUMN"
)

numeric_vars <- dataset_name |>
  dplyr::select(where(is.numeric), -ID_COLUMN) |> names()

outlier_details <- dataset_name |>
  dplyr::slice(which(as.data.frame(outlier_result)$Outlier == 1)) |>
  dplyr::select(ID_COLUMN, all_of(numeric_vars)) |>
  tidyr::pivot_longer(cols = -ID_COLUMN, names_to = "Variable", values_to = "Value") |>
  dplyr::left_join(
    dataset_name |> dplyr::select(all_of(numeric_vars)) |>
      tidyr::pivot_longer(everything(), names_to = "Variable", values_to = "AllValues") |>
      dplyr::group_by(Variable) |>
      dplyr::summarise(med = median(AllValues, na.rm = TRUE),
                       mad = mad(AllValues, na.rm = TRUE), .groups = "drop"),
    by = "Variable"
  ) |>
  dplyr::mutate(zscore_robust = abs((Value - med) / mad)) |>
  dplyr::filter(zscore_robust > 3.291, !is.na(Value), !is.infinite(zscore_robust)) |>
  dplyr::select(Variable, ID_COLUMN, Value, zscore_robust) |>
  dplyr::arrange(Variable, desc(zscore_robust))
```

**Multivariate** — Mahalanobis distance for detecting cases that are outlying across multiple variables simultaneously. This catches observations that are not extreme on any single variable but are unusual in combination:

```r
#| include: false

# Mahalanobis distance on complete cases
numeric_dat <- dataset_name |>
  dplyr::select(where(is.numeric), -ID_COLUMN) |>
  tidyr::drop_na()

if (nrow(numeric_dat) > ncol(numeric_dat) + 1) {
  mah_dist <- mahalanobis(numeric_dat,
    center = colMeans(numeric_dat),
    cov = cov(numeric_dat))
  # Chi-squared critical value (df = number of variables, α = 0.001)
  mah_cutoff <- qchisq(0.999, df = ncol(numeric_dat))
  mah_outliers <- which(mah_dist > mah_cutoff)
}
```

**Display** — show outlier counts as a horizontal bar chart and a filterable `reactable` table with the full HTML wrapper and CSS:

```r
# --- Outlier bar chart ---
#| fig-width: 10
#| fig-height: 6
#| fig-align: 'center'

outlier_details |>
  dplyr::count(Variable) |>
  ggplot(aes(x = reorder(Variable, n), y = n)) +
  geom_col(fill = "#fc9272") +
  coord_flip() +
  labs(x = NULL, y = "Number of Outliers",
       title = "Outlier Counts by Variable (MAD-based robust Z > 3.291)") +
  theme_minimal()
```

```r
# --- Filterable reactable table ---
#| warning: false

htmltools::browsable(
  htmltools::tagList(
    htmltools::tags$head(
      htmltools::tags$style(HTML("
        .rt-search { margin-bottom: 10px; }
        .header { box-shadow: 0 2px 4px rgba(0,0,0,0.1); padding: 1rem; }
      "))
    ),
    htmltools::div(class = "header",
      htmltools::h2("Outlier Details"),
      htmltools::tags$select(
        id = "var-filter",
        onchange = "Reactable.setFilter('outlier-tbl', 'Variable', this.value)",
        htmltools::tags$option(value = "", "All variables"),
        lapply(sort(unique(outlier_details$Variable)), function(v)
          htmltools::tags$option(value = v, v))
      )
    ),
    reactable::reactable(
      outlier_details,
      elementId = "outlier-tbl",
      filterable = TRUE,
      searchable = TRUE,
      defaultPageSize = 15,
      columns = list(
        zscore_robust = reactable::colDef(
          name = "Robust Z",
          format = reactable::colFormat(digits = 2),
          style = function(value) {
            color <- if (value > 5) "#d73027" else if (value > 3.291) "#fc9272" else NULL
            list(fontWeight = "bold", color = color)
          }
        )
      ),
      theme = reactable::reactableTheme(
        borderColor = "#dfe2e5",
        stripedColor = "#f6f8fa",
        headerStyle = list(borderColor = "#555")
      )
    )
  )
)
```

### 9. Pre–Post Analysis

Include when the dataset has matched baseline and follow-up observations. The `detect_prepost_pairs()` function identifies these automatically from variable naming patterns (`baseline_X`/`outcome_Nm_X` or `pre_X`/`post_X`).

**Reshape to long format, then use `arsenal::paired()`:**

```r
library(arsenal)

long_dat <- dataset_name |>
  dplyr::select(ID_COLUMN, baseline_var1, baseline_var2, outcome_6m_var1, outcome_6m_var2) |>
  tidyr::pivot_longer(cols = -ID_COLUMN, names_to = "Variable", values_to = "Response") |>
  dplyr::mutate(
    Time_Period = dplyr::case_when(
      stringr::str_detect(Variable, "baseline") ~ "Baseline",
      stringr::str_detect(Variable, "outcome_6m") ~ "Post",
      TRUE ~ NA_character_
    ),
    Variable = stringr::str_replace_all(Variable, "(baseline_|outcome_6m_)", "")
  ) |>
  tidyr::pivot_wider(names_from = Variable, values_from = Response)

# Wilcoxon Signed-Rank for continuous; McNemar for binary
result <- arsenal::paired(
  formula = Time_Period ~ var1 + var2,
  data = long_dat,
  id = ID_COLUMN,
  diff = TRUE,
  numeric.test = "signed.rank",
  signed.rank.exact = FALSE
)

summary(result, text = TRUE)
```

---

## Key Findings Section

End every report with a structured **Key Findings** section in plain Markdown (not a code chunk). Keep it terse and factual.

```markdown
# Key Findings

## Methods & Assumptions
- Dataset: [name], N = [n], variables analysed: [k]
- Spearman correlations used (robust for non-normal / ordinal data)
- Bivariate associations: Spearman for continuous predictors; Kruskal-Wallis/ANOVA for categorical
- Robust Z-score (MAD-based, threshold 3.291) + Mahalanobis distance for outlier detection
- Wilcoxon Signed-Rank test for pre–post comparisons (non-parametric)
- GGM network: EBICglasso with tuning = 0.5 (Spearman input via rank transformation)

## Main Findings
- [Bullet: most notable univariate distributional features]
- [Bullet: key correlations]
- [Bullet: significant bivariate associations — which predictors, direction, effect size]
- [Bullet: network centrality / factor structure if applicable]
- [Bullet: outlier summary — how many cases, which variables]
- [Bullet: pre–post changes if applicable]

## Limitations
- [Missing data: which variables, rough %, whether systematic]
- [Sample size caveat for network analysis if N < 200]
- [Any known coding or measurement issues]

## Reproducibility
- Seed: [value] (used for parallel analysis and bootstrapping)
```

Do NOT include R session info, package versions, or system details in the Reproducibility section — just the seed value.

---

## Style Conventions

- **bannerCommenter headers**: use `bannerCommenter::banner()` or the ASCII-box style (`##---`) for major code sections
- **Chunk options**: always include `#| warning: false` and `#| message: false` on display chunks; use `#| include: false` for setup-only chunks
- **`<br>` spacers**: insert `<br>` between major subsections for visual breathing room in the HTML output
- **Narrative prose / section explanations**: when a **type of analysis appears for the first time** (e.g., the first univariate summary table, the first correlation, the first bivariate test), add a single concise 1–2 sentence Markdown explanation *before* the code chunk explaining what the method is and what to look for. Do **not** repeat the explanation for every subsequent subsection using the same method — a heading is sufficient. Sample templates:
  - *Missing data*: "Missing values are summarised below; variables with >10% missingness warrant attention prior to analysis."
  - *Univariate descriptives*: "Each variable is summarised with its distribution, frequency counts (categorical), and descriptive statistics (numeric); inline bar charts show the shape at a glance."
  - *Pairwise correlations*: "Spearman correlations are shown for key numeric outcomes; non-significant pairs (p ≥ 0.05) are blanked; the interactive heatmap allows group-level filtering."
  - *Bivariate associations*: "Spearman correlation is used for continuous predictors; Kruskal-Wallis for categorical predictors; significant rows (p < 0.05) are highlighted."
  - *Outlier detection*: "Robust Z-scores (MAD-based, threshold 3.291 ≈ p < 0.001) flag univariate outliers; Mahalanobis distance detects multivariate outliers."
- **Piping**: use `|>` (native pipe) by default. `%>%` is acceptable if already present in the user's code — don't mix within a single file
- **Table output**: Always use `safe_gts()` for all univariate summary tables. `safe_gts()` wraps the full chain `gt_summarytools() |> gt_theme_538() |> as_raw_html()` and guards against zero-column and all-NA-numeric inputs. **Never** call `gt_summarytools()` directly in display chunks and **never** append `|> as_raw_html()` at the call site — it is already applied inside `safe_gts()`. The `as_raw_html()` step is mandatory: without it, `gt` objects may not render correctly in all Quarto HTML contexts (particularly in self-contained embeds).
- **Figure sizing**: set `#| fig-width:` and `#| fig-height:` explicitly on correlation/network plots; use `#| fig-align: 'center'`. For missing data plots, compute dynamically: `fig_h <- max(6, ceiling(n_vars * 0.35))` then use `#| fig-height: !expr fig_h`.
- **ggplot2 colors**: use `#fc9272` (salmon) for bar fills and `#d73027` (red) for emphasis/warnings
- **Filenames**: use date-stamped output convention — `Report__YYYYMMDD.qmd` (double underscore before date)

---

## Reference: Analysis Decision Tree

| Condition | Analysis to include |
|---|---|
| Any dataset | Missing data analysis (extent + patterns) + Univariate descriptives |
| ≥ 3 numeric/ordinal variables | Pairwise correlations (Spearman corrplot) |
| ≤ 15 key numeric variables | Also scatter-correlation matrix (`chart.Correlation()`) |
| Continuous outcome + mixed-type predictors | Bivariate association analysis (`test_associations()`) |
| Multi-item Likert scale (≥ 5 items) | Psychometric network analysis (GGM/EBICglasso) |
| Multi-item scale with unknown factor structure | Factor analysis (parallel analysis + varimax) |
| Numeric outcome variables | Outlier detection (univariate MAD + multivariate Mahalanobis) |
| Paired baseline + follow-up variables | Pre–post analysis (Wilcoxon / McNemar) |
| Grouping variable (arm/subgroup) | Subgroup-stratified network with `averageLayout()` |

---

## Defensive Coding Patterns

Some R packages have version-dependent behavior. Use these defensive patterns when needed:

1. **`gt::tab_style()` with conditional rows** — can fail with purrr/dplyr conflicts. Prefer `dplyr::mutate()` to create a flag column, then style based on that, rather than using `rows = col < val` in `tab_style()`.
2. **Psychometric network plots** — always use `plot()` on bootnet objects for network visualizations. Only use `qgraph::qgraph()` for psychonetrics omega matrices (which don't have a bootnet `plot()` method). Do NOT use `qgraph::qgraph(net$graph, ...)` on bootnet objects — this bypasses edge weight scaling.
3. **`qgraph::centralityTable()`** — if centrality is requested, measure column values may be "Strength", "InStrength", or "OutStrength" depending on version. Use `intersect()` to find the right column.
4. **`psych::alpha()$total`** — if reliability is requested, field names vary (`average_r` vs `av.r`, `nvar` vs `n`). Use the `safe_alpha()` wrapper.

---

## Rendering

After writing the `.qmd`, render it:

```bash
quarto render path/to/report.qmd --to html
# Or for GitHub-flavored Markdown:
quarto render path/to/report.qmd --to gfm
```

If rendering fails due to missing packages, report the specific missing package(s) to the user. Do not silently omit analysis sections — instead, comment them out with a note.
