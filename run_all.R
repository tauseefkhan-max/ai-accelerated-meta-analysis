# ==============================================================================
# One-Command End-to-End Pipeline Runner
# Default (no args): runs the complete SYNTHETIC example in example/input -> example/output.
# Real review usage (never overwrites user inputs):
#   Rscript run_all.R --input-dir=my_review/input --output-dir=my_review/output \
#     --outcome="Outcome (units)" --sm=MD --label-left="Favours Intervention"
# Licence: MIT (see LICENSE)
# ==============================================================================

source(file.path("example", "make_example_data.R"))
source(file.path("R", "functions.R"))
source(file.path("R", "01_deduplicate.R"))
source(file.path("R", "02_effect_sizes.R"))
source(file.path("R", "03_meta_analysis.R"))
source(file.path("R", "04_subgroups_and_small_study.R"))
source(file.path("R", "05_prisma_flow.R"))
source(file.path("R", "06_sof_table.R"))

run_all <- function(input_dir = file.path("example", "input"),
                    output_dir = file.path("example", "output"),
                    generate_example = NULL,
                    sm = "MD",
                    outcome_label = NULL,
                    label_left = NULL,
                    label_right = "Favours Control",
                    subgroup_col = "subgroup_setting",
                    subgroup_label = "Clinical Setting",
                    protocol_r_within = NA_real_) {
  if (is.null(generate_example)) {
    default_in <- normalizePath(file.path("example", "input"), mustWork = FALSE)
    target_in <- normalizePath(input_dir, mustWork = FALSE)
    generate_example <- identical(target_in, default_in)
  }

  if (isTRUE(generate_example)) {
    message("=== 0. Generating SYNTHETIC example inputs ===")
    make_example_data(input_dir = input_dir)
  } else {
    message("=== 0. Using existing review inputs in: ", input_dir, " ===")
  }

  message("=== 1. R/01 (Workflow Stage 03): Deduplicating search exports ===")
  run_01_deduplicate(input_dir = input_dir, output_dir = output_dir)

  message("=== 2. R/02 (Workflow Stage 06): Computing effect sizes & SD screen ===")
  run_02_effect_sizes(
    input_dir = input_dir, output_dir = output_dir,
    effect_measure = sm, protocol_r_within = protocol_r_within
  )

  message("=== 3. R/03 (Workflow Stage 07): Fitting REML + HKSJ meta-analysis ===")
  run_03_meta_analysis(
    output_dir = output_dir, sm = sm, outcome_label = outcome_label,
    label_left = label_left, label_right = label_right
  )

  message("=== 4. R/04 (Workflow Stage 07): Running subgroup & small-study checks ===")
  run_04_subgroups_and_small_study(
    output_dir = output_dir, subgroup_col = subgroup_col,
    subgroup_label = subgroup_label, effect_measure = sm,
    label_left = label_left, label_right = label_right
  )

  message("=== 5. R/05 (Workflow Stage 09): Reconciling PRISMA 2020 counts & IDs ===")
  run_05_prisma_flow(input_dir = input_dir, output_dir = output_dir)

  message("=== 6. R/06 (Workflow Stage 08): Building Summary of Findings table ===")
  run_06_sof_table(input_dir = input_dir, output_dir = output_dir)

  message("=== Pipeline complete (exit 0). Outputs in: ", output_dir, " ===")
  invisible(output_dir)
}

if (sys.nframe() == 0L) {
  cli <- parse_cli_args()
  in_dir <- if (!is.null(cli$input_dir)) cli$input_dir else file.path("example", "input")
  out_dir <- if (!is.null(cli$output_dir)) cli$output_dir else file.path("example", "output")
  run_all(
    input_dir = in_dir,
    output_dir = out_dir,
    generate_example = if (isTRUE(cli$example)) TRUE else NULL,
    sm = if (!is.null(cli$sm)) cli$sm else "MD",
    outcome_label = cli$outcome,
    label_left = cli$label_left,
    label_right = if (!is.null(cli$label_right)) cli$label_right else "Favours Control",
    subgroup_col = if (!is.null(cli$subgroup_col)) cli$subgroup_col else "subgroup_setting",
    subgroup_label = if (!is.null(cli$subgroup_label)) cli$subgroup_label else "Clinical Setting",
    protocol_r_within = if (!is.null(cli$r_within)) as.numeric(cli$r_within) else NA_real_
  )
}
