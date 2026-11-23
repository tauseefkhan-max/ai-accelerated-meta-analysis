library(testthat)

source(file.path("example", "make_example_data.R"))
source(file.path("R", "functions.R"))
source(file.path("R", "01_deduplicate.R"))
source(file.path("R", "02_effect_sizes.R"))
source(file.path("R", "03_meta_analysis.R"))
source(file.path("R", "04_subgroups_and_small_study.R"))
source(file.path("R", "05_prisma_flow.R"))
source(file.path("R", "06_sof_table.R"))
source("run_all.R")

testthat::test_dir(file.path("tests", "testthat"), stop_on_failure = TRUE)
