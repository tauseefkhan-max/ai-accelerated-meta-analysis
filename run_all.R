# ==============================================================================
# One-Command End-to-End Pipeline Runner
# Runs the complete SYNTHETIC example workflow from raw search exports through
# deduplication, effect-size conversion, REML+HKSJ meta-analysis, subgroups,
# small-study checks, PRISMA reconciliation, and Summary of Findings table.
# Usage: Rscript run_all.R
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
                    output_dir = file.path("example", "output")) {
  message("=== 0. Generating SYNTHETIC example inputs ===")
  make_example_data(input_dir = input_dir)

  message("=== 1. Deduplicating search exports ===")
  run_01_deduplicate(input_dir = input_dir, output_dir = output_dir)

  message("=== 2. Computing effect sizes & SD plausibility screen ===")
  run_02_effect_sizes(input_dir = input_dir, output_dir = output_dir)

  message("=== 3. Fitting REML + HKSJ meta-analysis & sensitivity suite ===")
  run_03_meta_analysis(output_dir = output_dir)

  message("=== 4. Running subgroup & small-study checks ===")
  run_04_subgroups_and_small_study(output_dir = output_dir)

  message("=== 5. Reconciling PRISMA 2020 counts & study IDs ===")
  run_05_prisma_flow(input_dir = input_dir, output_dir = output_dir)

  message("=== 6. Building Summary of Findings table ===")
  run_06_sof_table(input_dir = input_dir, output_dir = output_dir)

  message("=== Pipeline complete (exit 0). Outputs in: ", output_dir, " ===")
  invisible(output_dir)
}

if (sys.nframe() == 0L) {
  run_all()
}
