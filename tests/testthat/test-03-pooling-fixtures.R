# Independent closed-form + metafor::rma.uni verifier (zero reliance on meta internals)
independent_reml_check <- function(yi, sei) {
  k <- length(yi)
  rma_reml <- metafor::rma.uni(yi = yi, sei = sei, method = "REML")
  tau2 <- as.numeric(rma_reml$tau2)
  w <- 1 / (sei^2 + tau2)
  mu <- sum(w * yi) / sum(w)
  se_classic <- sqrt(1 / sum(w))

  # Classic Wald 95% CI
  z975 <- stats::qnorm(0.975)
  wald_low <- mu - z975 * se_classic
  wald_high <- mu + z975 * se_classic

  # Hartung-Knapp SE and CI + Jackson (2017) Hybrid 2 (adhoc.hakn.ci = "ci")
  q_hk <- sum(w * (yi - mu)^2) / (k - 1)
  se_hk_raw <- sqrt(q_hk / sum(w))
  t975 <- stats::qt(0.975, df = k - 1)
  hk_raw_low <- mu - t975 * se_hk_raw
  hk_raw_high <- mu + t975 * se_hk_raw

  # Hybrid 2 ("ci"): choose wider interval between HK and classic Wald
  if ((hk_raw_high - hk_raw_low) >= (wald_high - wald_low)) {
    hk_low <- hk_raw_low
    hk_high <- hk_raw_high
  } else {
    hk_low <- wald_low
    hk_high <- wald_high
  }

  # Prediction interval: method.predict = "HK", adhoc.hakn.pi = "se" -> max(SE_HK, SE_classic)
  se_hk_pi <- max(se_hk_raw, se_classic)
  pi_hk_low <- mu - t975 * sqrt(tau2 + se_hk_pi^2)
  pi_hk_high <- mu + t975 * sqrt(tau2 + se_hk_pi^2)

  # Prediction interval: method.predict = "V" (Veroniki 2019, classic SE, t_{k-1})
  pi_v_low <- mu - t975 * sqrt(tau2 + se_classic^2)
  pi_v_high <- mu + t975 * sqrt(tau2 + se_classic^2)

  list(
    mu = mu, tau2 = tau2,
    wald_low = wald_low, wald_high = wald_high,
    hk_low = hk_low, hk_high = hk_high,
    pi_hk_low = pi_hk_low, pi_hk_high = pi_hk_high,
    pi_v_low = pi_v_low, pi_v_high = pi_v_high
  )
}

make_fixture_df <- function(yi, sei) {
  k <- length(yi)
  data.frame(
    study_id = sprintf("F%02d", seq_len(k)),
    study_label = sprintf("Fixture %02d", seq_len(k)),
    design = rep("parallel", k),
    value_type = rep("change", k),
    subgroup_setting = rep(c("A", "B"), length.out = k),
    rob2_overall = rep("Low", k),
    effect = yi,
    se = sei,
    data_imputed = rep(FALSE, k),
    stringsAsFactors = FALSE
  )
}

test_that("Pooling matches independent REML+HKSJ/Wald/PI calculation to 1e-6 on k=2, k=5 (tau2=0), and k=12", {
  fixtures <- list(
    k2 = list(yi = c(-1.8, -3.2), sei = c(0.6, 0.7)),
    k5_zero_tau = list(yi = c(-2.0, -2.1, -1.9, -2.05, -1.95), sei = c(0.5, 0.6, 0.55, 0.65, 0.52)),
    k12 = list(
      yi = c(-3.4, -1.9, -2.7, -0.2, -3.8, -1.1, -4.2, -2.7, -0.6, -2.4, -2.4, -3.0),
      sei = c(0.77, 0.64, 0.93, 1.05, 0.68, 0.75, 0.81, 0.78, 1.03, 0.88, 0.80, 0.60)
    )
  )

  for (nm in names(fixtures)) {
    fx <- fixtures[[nm]]
    df <- make_fixture_df(fx$yi, fx$sei)
    ref <- independent_reml_check(fx$yi, fx$sei)

    m_hk <- fit_meta_primary(df, sm = "MD", method.predict = "HK")
    m_wald <- stats::update(m_hk, method.random.ci = "classic", adhoc.hakn.ci = "",
                            method.predict = "V", adhoc.hakn.pi = "")

    # Confirm exact estimator & interval settings reported by the fitted meta object
    expect_equal(m_hk$method.tau, "REML", info = nm)
    expect_equal(m_hk$method.random.ci, "HK", info = nm)
    expect_equal(m_hk$adhoc.hakn.ci, "ci", info = nm)
    expect_equal(m_hk$method.predict, "HK", info = nm)

    # Estimate and tau^2
    expect_equal(m_hk$TE.random, ref$mu, tolerance = 1e-6, info = nm)
    expect_equal(m_hk$tau2, ref$tau2, tolerance = 1e-6, info = nm)

    # Both intervals: HKSJ (with adhoc=ci) and Wald
    expect_equal(m_hk$lower.random, ref$hk_low, tolerance = 1e-6, info = nm)
    expect_equal(m_hk$upper.random, ref$hk_high, tolerance = 1e-6, info = nm)
    expect_equal(m_wald$lower.random, ref$wald_low, tolerance = 1e-6, info = nm)
    expect_equal(m_wald$upper.random, ref$wald_high, tolerance = 1e-6, info = nm)

    # Adhoc guard: HKSJ CI must NEVER be narrower than Wald CI
    expect_gte((m_hk$upper.random - m_hk$lower.random) + 1e-12,
               m_wald$upper.random - m_wald$lower.random)

    # Prediction intervals (for k >= 3; k=2 has NA PI in meta by design)
    if (length(fx$yi) >= 3L) {
      expect_equal(m_hk$lower.predict, ref$pi_hk_low, tolerance = 1e-6, info = nm)
      expect_equal(m_hk$upper.predict, ref$pi_hk_high, tolerance = 1e-6, info = nm)
      expect_equal(m_wald$lower.predict, ref$pi_v_low, tolerance = 1e-6, info = nm)
      expect_equal(m_wald$upper.predict, ref$pi_v_high, tolerance = 1e-6, info = nm)
    }

    if (nm == "k5_zero_tau") {
      expect_equal(m_hk$tau2, 0, tolerance = 1e-10)
    }
    if (nm == "k2") {
      expect_true(isTRUE(m_hk$common))
    }
  }
})

test_that("Stage 03 script runs, writes non-clipped forest plot, and reports REML+HKSJ", {
  tmp_in <- tempfile("in03_")
  tmp_out <- tempfile("out03_")
  make_example_data(tmp_in)
  run_02_effect_sizes(tmp_in, tmp_out)
  res <- run_03_meta_analysis(tmp_out)

  expect_equal(res$model$method.tau, "REML")
  expect_equal(res$model$method.random.ci, "HK")
  expect_equal(res$model$adhoc.hakn.ci, "ci")
  expect_true(file.exists(file.path(tmp_out, "meta_summary.csv")))
  expect_true(file.exists(file.path(tmp_out, "forest_plot.png")))
  expect_true(file.exists(file.path(tmp_out, "forest_plot.pdf")))
  # Axis never clips any study CI or prediction interval
  expect_lte(res$xlim[1L], min(res$model$lower, res$model$lower.predict, na.rm = TRUE))
  expect_gte(res$xlim[2L], max(res$model$upper, res$model$upper.predict, na.rm = TRUE))
})
