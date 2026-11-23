# ==============================================================================
# Stage 03 — Primary Meta-Analysis, Forest Plot, and Prespecified Sensitivity
# Primary: Random-effects REML + HKSJ (adhoc.hakn.ci = "ci") + 95% PI (k >= 5).
# Sensitivity: Wald CI, DL tau^2, common effect (k <= 3), excl. High RoB,
# excl. imputed data. Never clips confidence or prediction intervals.
# Licence: MIT (see LICENSE)
# ==============================================================================

if (!exists("fit_meta_primary", mode = "function")) {
  source(file.path("R", "functions.R"))
}

run_03_meta_analysis <- function(output_dir = file.path("example", "output"),
                                 sm = "MD",
                                 outcome_label = "Continuous Biomarker Y (units)") {
  es_path <- file.path(output_dir, "effect_sizes.csv")
  if (!file.exists(es_path)) stop("Run R/02_effect_sizes.R first; missing: ", es_path)
  es_df <- utils::read.csv(es_path, stringsAsFactors = FALSE)

  m_primary <- fit_meta_primary(es_df, sm = sm, method.predict = "HK")
  summary_df <- run_sensitivity_suite(es_df, m_primary, sm = sm)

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
      leftlabs = c("Study", "Measure", "RoB 2", sm, "95% CI"),
      rightcols = c("w.random"),
      rightlabs = c("Weight"),
      label.left = "Favours Intervention X",
      label.right = "Favours Control",
      xlab = paste0(sm, " — ", outcome_label, " (SYNTHETIC)")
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
  res <- run_03_meta_analysis()
  p <- res$summary[1L, ]
  message(sprintf(
    "Stage 03 done: k = %d, REML+HKSJ %s = %.2f (95%% CI %.2f to %.2f), tau2 = %.3f, I2 = %.1f%%.",
    p$k, res$model$sm, p$estimate, p$ci_low, p$ci_high, p$tau2, p$i2_pct
  ))
}
