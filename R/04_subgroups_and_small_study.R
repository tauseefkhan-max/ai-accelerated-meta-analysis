# ==============================================================================
# Stage 04 — Prespecified Subgroups & Small-Study Effects (Handbook 10.11, 13.3)
# Formal test for subgroup differences; contour-enhanced funnel plot at k >= 10;
# Egger test for MD only (plot-only for SMD/RR per Handbook 13.3.4.4).
# Licence: MIT (see LICENSE)
# ==============================================================================

if (!exists("run_subgroup_analysis", mode = "function")) {
  source(file.path("R", "functions.R"))
}

run_04_subgroups_and_small_study <- function(output_dir = file.path("example", "output"),
                                             subgroup_col = "subgroup_setting",
                                             subgroup_label = "Clinical Setting",
                                             effect_measure = "MD") {
  es_path <- file.path(output_dir, "effect_sizes.csv")
  m_path <- file.path(output_dir, "meta_primary.rds")
  if (!file.exists(es_path) || !file.exists(m_path)) {
    stop("Run R/02_effect_sizes.R and R/03_meta_analysis.R first.")
  }

  es_df <- utils::read.csv(es_path, stringsAsFactors = FALSE)
  m_primary <- readRDS(m_path)

  # 1. Prespecified subgroup analysis
  sg <- run_subgroup_analysis(m_primary, es_df[[subgroup_col]], subgroup_name = subgroup_label)
  utils::write.csv(sg$summary, file.path(output_dir, "subgroup_summary.csv"), row.names = FALSE)

  all_bounds <- c(sg$model$lower, sg$model$upper, sg$model$lower.random, sg$model$upper.random, 0)
  rng <- range(all_bounds, na.rm = TRUE)
  pad <- 0.08 * diff(rng)
  xlim_sg <- c(floor((rng[1L] - pad) * 2) / 2, ceiling((rng[2L] + pad) * 2) / 2)

  draw_sg <- function() {
    meta::forest(
      sg$model,
      xlim = xlim_sg,
      prediction = FALSE,
      print.tau2 = TRUE,
      print.I2 = TRUE,
      print.subgroup.labels = TRUE,
      label.left = "Favours Intervention X",
      label.right = "Favours Control"
    )
  }

  grDevices::png(file.path(output_dir, "forest_subgroup.png"), width = 11, height = 7.5, units = "in", res = 300)
  draw_sg()
  grDevices::dev.off()

  grDevices::pdf(file.path(output_dir, "forest_subgroup.pdf"), width = 11, height = 7.5)
  draw_sg()
  grDevices::dev.off()

  # 2. Small-study effects check (Handbook 13.3.4.2-13.3.4.5)
  ss <- run_small_study_check(m_primary, effect_measure = effect_measure)
  ss_df <- data.frame(
    k = m_primary$k,
    effect_measure = effect_measure,
    funnel_plotted = ss$run_funnel,
    asymmetry_test_run = ss$run_test,
    test_name = ss$test_name,
    statistic = ss$statistic,
    p_value = ss$p_value,
    note = ss$note,
    stringsAsFactors = FALSE
  )
  utils::write.csv(ss_df, file.path(output_dir, "small_study_check.csv"), row.names = FALSE)

  if (isTRUE(ss$run_funnel)) {
    draw_funnel <- function() {
      meta::funnel(
        m_primary,
        contour = c(0.90, 0.95, 0.99),
        col.contour = c("#CBD5E1", "#E2E8F0", "#F1F5F9"),
        studlab = FALSE,
        xlab = paste0(effect_measure, " (SYNTHETIC)")
      )
      graphics::legend(
        "topright",
        legend = c("p < 0.01", "0.01 < p < 0.05", "0.05 < p < 0.10", "p > 0.10"),
        fill = c("#F1F5F9", "#E2E8F0", "#CBD5E1", "white"),
        bty = "n", cex = 0.85
      )
      graphics::title("Contour-Enhanced Funnel Plot (SYNTHETIC)")
    }

    grDevices::png(file.path(output_dir, "funnel_plot.png"), width = 7.5, height = 6, units = "in", res = 300)
    draw_funnel()
    grDevices::dev.off()

    grDevices::pdf(file.path(output_dir, "funnel_plot.pdf"), width = 7.5, height = 6)
    draw_funnel()
    grDevices::dev.off()
  }

  invisible(list(subgroup = sg, small_study = ss_df))
}

if (sys.nframe() == 0L) {
  res <- run_04_subgroups_and_small_study()
  message(sprintf(
    "Stage 04 done: subgroup Q-between P = %.3f; small-study test = %s (P = %s).",
    res$subgroup$summary$p_interaction[1L],
    res$small_study$test_name,
    ifelse(is.na(res$small_study$p_value), "NA", sprintf("%.3f", res$small_study$p_value))
  ))
}
