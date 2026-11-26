# ==============================================================================
# R/04 (Workflow Stage 07) — Prespecified Subgroups & Small-Study Effects
# Formal test for subgroup differences; contour-enhanced funnel plot at k >= 10;
# Egger test for MD only (plot-only for SMD/RR per Handbook 13.3.4.4).
# Usage: Rscript R/04_subgroups_and_small_study.R [--output-dir=DIR]
#        [--subgroup-col=COL] [--subgroup-label="..."] [--sm=MD|SMD]
# Licence: MIT (see LICENSE)
# ==============================================================================

if (!exists("run_subgroup_analysis", mode = "function")) {
  source(file.path("R", "functions.R"))
}

run_04_subgroups_and_small_study <- function(output_dir = file.path("example", "output"),
                                             subgroup_col = "subgroup_setting",
                                             subgroup_label = "Clinical Setting",
                                             effect_measure = "MD",
                                             label_left = NULL,
                                             label_right = "Favours Control") {
  es_path <- file.path(output_dir, "effect_sizes.csv")
  m_path <- file.path(output_dir, "meta_primary.rds")
  if (!file.exists(es_path) || !file.exists(m_path)) {
    stop("Run R/02_effect_sizes.R and R/03_meta_analysis.R first.")
  }

  es_df <- utils::read.csv(es_path, stringsAsFactors = FALSE)
  m_primary <- readRDS(m_path)

  is_syn <- is_synthetic_df(es_df)
  if (is.null(label_left)) {
    label_left <- if (is_syn) "Favours Intervention X" else "Favours Intervention"
  }
  syn_tag <- if (is_syn) " (SYNTHETIC)" else ""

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
      leftcols = c("studlab", "effect", "ci"),
      leftlabs = c("Study", effect_measure, "95% CI"),
      rightcols = c("w.random"),
      rightlabs = c("Weight"),
      label.left = label_left,
      label.right = label_right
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
        xlab = paste0(effect_measure, syn_tag)
      )
      graphics::legend(
        "topright",
        legend = c("p < 0.01", "0.01 < p < 0.05", "0.05 < p < 0.10", "p > 0.10"),
        fill = c("#F1F5F9", "#E2E8F0", "#CBD5E1", "white"),
        bty = "n", cex = 0.85
      )
      graphics::title(paste0("Contour-Enhanced Funnel Plot", syn_tag))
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
  cli <- parse_cli_args()
  res <- run_04_subgroups_and_small_study(
    output_dir = if (!is.null(cli$output_dir)) cli$output_dir else file.path("example", "output"),
    subgroup_col = if (!is.null(cli$subgroup_col)) cli$subgroup_col else "subgroup_setting",
    subgroup_label = if (!is.null(cli$subgroup_label)) cli$subgroup_label else "Clinical Setting",
    effect_measure = if (!is.null(cli$sm)) cli$sm else "MD",
    label_left = cli$label_left,
    label_right = if (!is.null(cli$label_right)) cli$label_right else "Favours Control"
  )
  message(sprintf(
    "R/04 (Workflow Stage 07) done: subgroup Q-between P = %.3f; small-study test = %s (P = %s).",
    res$subgroup$summary$p_interaction[1L],
    res$small_study$test_name,
    ifelse(is.na(res$small_study$p_value), "NA", sprintf("%.3f", res$small_study$p_value))
  ))
}
