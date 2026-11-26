# ==============================================================================
# R/03 (Workflow Stage 07) — Primary Meta-Analysis, Forest Plot & Sensitivity
# Primary: Random-effects REML + HKSJ (adhoc.hakn.ci = "ci") + 95% PI (k >= 5).
# Sensitivity: Wald CI, DL tau^2, common effect (k <= 3), excl. High RoB,
# excl. imputed data. Never clips confidence or prediction intervals.
# Usage: Rscript R/03_meta_analysis.R [--output-dir=DIR] [--sm=MD|SMD]
#        [--outcome="Outcome (units)"] [--label-left="..."] [--label-right="..."]
# Licence: MIT (see LICENSE)
# ==============================================================================

if (!exists("fit_meta_primary", mode = "function")) {
  source(file.path("R", "functions.R"))
}

run_03_meta_analysis <- function(output_dir = file.path("example", "output"),
                                 sm = NULL,
                                 outcome_label = NULL,
                                 label_left = NULL,
                                 label_right = NULL) {
  es_path <- file.path(output_dir, "effect_sizes.csv")
  if (!file.exists(es_path)) stop("Run R/02_effect_sizes.R first; missing: ", es_path)
  es_df <- utils::read.csv(es_path, stringsAsFactors = FALSE)

  m_primary <- fit_meta_primary(es_df, sm = sm, method.predict = "HK")
  sm_use <- m_primary$sm
  summary_df <- run_sensitivity_suite(es_df, m_primary, sm = sm_use)

  is_syn <- is_synthetic_df(es_df)
  if (is.null(outcome_label)) {
    outcome_label <- if (is_syn) "Continuous Biomarker Y (units)" else "Outcome"
  }
  if (is.null(label_left)) {
    label_left <- if (is_syn) "Favours Intervention X" else "Lower in Intervention"
  }
  if (is.null(label_right)) {
    label_right <- if (is_syn) "Favours Control" else "Higher in Intervention"
  }
  xlab_txt <- paste0(sm_use, " — ", outcome_label, if (is_syn) " (SYNTHETIC)" else "")

  utils::write.csv(summary_df, file.path(output_dir, "meta_summary.csv"), row.names = FALSE)
  saveRDS(m_primary, file.path(output_dir, "meta_primary.rds"))

  # Data-derived x-axis limits so no study CI, pooled CI, or PI is ever clipped
  all_bounds <- c(
    m_primary$lower, m_primary$upper,
    m_primary$lower.random, m_primary$upper.random,
    if (m_primary$k >= 5L) c(m_primary$lower.predict, m_primary$upper.predict) else numeric(0),
    0
  )
  rng <- range(all_bounds, na.rm = TRUE)
  pad <- 0.08 * diff(rng)
  xlim_auto <- c(floor((rng[1L] - pad) * 2) / 2, ceiling((rng[2L] + pad) * 2) / 2)

  draw_forest <- function() {
    meta::forest(
      m_primary,
      sortvar = es_df$study_id,
      xlim = xlim_auto,
      prediction = (m_primary$k >= 5L),
      print.tau2 = TRUE,
      print.tau2.ci = TRUE,
      print.I2 = TRUE,
      print.pval.Q = TRUE,
      leftcols = c("studlab", "value_type", "rob2_overall", "effect", "ci"),
      leftlabs = c("Study", "Measure", "RoB 2", sm_use, "95% CI"),
      rightcols = c("w.random"),
      rightlabs = c("Weight"),
      label.left = label_left,
      label.right = label_right,
      xlab = xlab_txt
    )
  }

  grDevices::png(file.path(output_dir, "forest_plot.png"), width = 11, height = 6.5, units = "in", res = 300)
  draw_forest()
  grDevices::dev.off()

  grDevices::pdf(file.path(output_dir, "forest_plot.pdf"), width = 11, height = 6.5)
  draw_forest()
  grDevices::dev.off()

  invisible(list(model = m_primary, summary = summary_df, xlim = xlim_auto))
}

if (sys.nframe() == 0L) {
  cli <- parse_cli_args()
  res <- run_03_meta_analysis(
    output_dir = if (!is.null(cli$output_dir)) cli$output_dir else file.path("example", "output"),
    sm = cli$sm,
    outcome_label = cli$outcome,
    label_left = cli$label_left,
    label_right = cli$label_right
  )
  p <- res$summary[1L, ]
  message(sprintf(
    "R/03 (Workflow Stage 07) done: k = %d, REML+HKSJ %s = %.2f (95%% CI %.2f to %.2f), tau2 = %.3f, I2 = %.1f%%.",
    p$k, res$model$sm, p$estimate, p$ci_low, p$ci_high, p$tau2, p$i2_pct
  ))
}
