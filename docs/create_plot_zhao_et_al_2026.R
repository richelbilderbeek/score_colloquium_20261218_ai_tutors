#!/bin/env Rscript
setwd("~/GitHubs/score_colloquium_20261218_ai_tutors/")

read_data <- function() {
  readODS::read_ods("data_zhao_et_al_2026.ods", progress = FALSE)
}
testthat::expect_no_error(read_data())

get_wide_data <- function() {
  t <- read_data()
  names(t) <- c(
    "outcome",
    "ai_mean", "ai_stddev",
    "blended_mean", "blended_stddev",
    "traditional_mean", "traditional_stddev",
    "f", "p", "n_squared"
  )
  t$outcome <- t$outcome |> dplyr::recode_values(
    "Module score" ~ "MS",
    "Final comprehensive score" ~ "FCS",
    "Knowledge graph comprehension" ~ "KGC",
    "Knowledge retention rate (%)" ~ "KRR",
    "Case inference accuracy (%)" ~ "CIA"
  )
  t$ai_low <- t$ai_mean - t$ai_stddev
  t$ai_high <- t$ai_mean + t$ai_stddev
  t$blended_low <- t$blended_mean - t$blended_stddev
  t$blended_high <- t$blended_mean + t$blended_stddev
  t$traditional_low <- t$traditional_mean - t$traditional_stddev
  t$traditional_high <- t$traditional_mean + t$traditional_stddev
  t |> dplyr::select(
    outcome,
    ai_mean, ai_stddev, ai_low, ai_high,
    blended_mean, blended_stddev, blended_low, blended_high,
    traditional_mean, traditional_stddev, traditional_low, traditional_high
  )
}
testthat::expect_no_error(get_wide_data())
testthat::expect_equal(
  names(get_wide_data()),
  c(
    "outcome",
    "ai_mean", "ai_stddev", "ai_low", "ai_high",
    "blended_mean", "blended_stddev", "blended_low", "blended_high",
    "traditional_mean", "traditional_stddev", "traditional_low", "traditional_high"
  )
)

get_tidy_data <- function() {
  t <- get_wide_data() |> tidyr::pivot_longer(!outcome)
  t$outcome <- as.factor(t$outcome)
  # t$name <- as.factor(t$name)
  t$group <- stringr::str_match(t$name, "(.*)_")[, 2]
  t$measurement <- stringr::str_match(t$name, "_(.*)")[, 2]
  t$name <- NULL
  t$group <- as.factor(t$group)
  t$measurement <- as.factor(t$measurement)
  t |> dplyr::select(outcome, group, measurement, value)
}
testthat::expect_no_error(get_tidy_data())



plot_data <- function(t) {

  t_errors <- t |>
    tidyr::pivot_wider(names_from = measurement, values_from = value)

  ggplot2::ggplot(
    t |> dplyr::filter(measurement == "mean"),
    ggplot2::aes(x = group, y = value)
  ) +
    ggplot2::geom_col() +
    ggplot2::geom_errorbar(
      data = t_errors,
      ggplot2::aes(x = group, y = mean, ymin = low, ymax = high),
      width = 0.5
    ) + ggplot2::facet_wrap(. ~ outcome, scales = "free") +
    ggplot2::theme(axis.text.x = ggplot2::element_text(angle = 45, hjust = 1)) +
    ggplot2::labs(

      caption = paste0(
        "CIA: Case inference accuracy (%), ",
        "FCS: Final comprehensive score, \n",
        "KGC: Knowledge graph comprehension, ",
        "KRR: Knowledge retention rate (%), \n",
        "MS: Module score"
      )
    )
}
plot_data(get_tidy_data())
ggplot2::ggsave("zhao_et_al_2026_table_3_all.svg", width = 7, height = 5)

plot_data(get_tidy_data() |> dplyr::filter(group != "blended"))
ggplot2::ggsave("zhao_et_al_2026_table_3.svg", width = 7, height = 5)

get_relative_increase_table <- function() {
  t_traditional_to_ai <- get_tidy_data() |>
    dplyr::filter(measurement == "mean") |>
    dplyr::filter(group != "blended") |>
    tidyr::pivot_wider(names_from = group, values_from = value)
  t_traditional_to_ai$increase <- (t_traditional_to_ai$ai - t_traditional_to_ai$traditional) / t_traditional_to_ai$traditional
  t_traditional_to_ai$increase_percentage <- t_traditional_to_ai$increase * 100.0
  t_traditional_to_ai <- t_traditional_to_ai |> dplyr::select(outcome, increase_percentage)
  names(t_traditional_to_ai) <- c("outcome", "t_to_a")

  t_traditional_to_blended <- get_tidy_data() |>
    dplyr::filter(measurement == "mean") |>
    dplyr::filter(group != "ai") |>
    tidyr::pivot_wider(names_from = group, values_from = value)
  t_traditional_to_blended$increase <- (t_traditional_to_blended$blended - t_traditional_to_blended$traditional) / t_traditional_to_blended$traditional
  t_traditional_to_blended$increase_percentage <- t_traditional_to_blended$increase * 100.0
  t_traditional_to_blended <- t_traditional_to_blended |> dplyr::select(outcome, increase_percentage)
  names(t_traditional_to_blended) <- c("outcome", "t_to_b")

  t_blended_to_ai <- get_tidy_data() |>
    dplyr::filter(measurement == "mean") |>
    dplyr::filter(group != "traditional") |>
    tidyr::pivot_wider(names_from = group, values_from = value)
  t_blended_to_ai$increase <- (t_blended_to_ai$ai - t_blended_to_ai$blended) / t_blended_to_ai$blended
  t_blended_to_ai$increase_percentage <- t_blended_to_ai$increase * 100.0
  t_blended_to_ai <- t_blended_to_ai |> dplyr::select(outcome, increase_percentage)
  names(t_blended_to_ai) <- c("outcome", "b_to_a")

  t <- merge(merge(t_traditional_to_blended, t_traditional_to_ai), t_blended_to_ai)
  t
}
t <- get_relative_increase_table()
readr::write_lines(knitr::kable(t), "relative_increase.txt")


calc_cohens_d <- function(mean_1, mean_2, stddev_1, stddev_2, n_1, n_2) {
  testthat::expect_true(n_1 > 1)
  testthat::expect_true(n_2 > 1)
  # s: pooled standard deviation
  s <- sqrt(
    (((n_1 - 1) * (stddev_1 ^ 2)) + ((n_2 - 1) * (stddev_2 ^ 2))) /
    (n_1 + n_2 - 2)
  )
  testthat::expect_true(s >= min(stddev_1, stddev_2))
  testthat::expect_true(s <= max(stddev_1, stddev_2))

  d <- (mean_2 - mean_1) / s
  d
}
testthat::expect_equal(
  0.1,
  calc_cohens_d(
    mean_1 = 1.0, mean_2 = 1.1,
    stddev_1 = 1.0, stddev_2 = 1.0,
    n_1 = 10, n_2 = 10
  )
)

testthat::expect_equal(
  1.0,
  calc_cohens_d(
    mean_1 = 1.0, mean_2 = 2.0,
    stddev_1 = 1.0, stddev_2 = 1.0,
    n_1 = 10, n_2 = 10
  )
)
testthat::expect_equal(
  0.5,
  calc_cohens_d(
    mean_1 = 1.0, mean_2 = 2.0,
    stddev_1 = 2.0, stddev_2 = 2.0,
    n_1 = 10, n_2 = 10
  )
)

get_effect_size_table <- function() {
  t <- get_wide_data()
  t$es_t_to_b <- NA
  t$es_t_to_a <- NA
  t$es_b_to_a <- NA
  for (row_index in seq_len(nrow(t))) {
    mean_t <- t$traditional_mean[row_index]
    mean_b <- t$blended_mean[row_index]
    mean_a <- t$ai_mean[row_index]
    stddev_t <- t$traditional_stddev[row_index]
    stddev_b <- t$blended_stddev[row_index]
    stddev_a <- t$ai_stddev[row_index]
    # Number of people in each group, from the paper
    n_t <- 101
    n_b <- 100
    n_a <- 100
    cohen_t_to_b <- calc_cohens_d(mean_1 = mean_t, mean_2 = mean_b, stddev_1 = stddev_t, stddev_2 = stddev_b, n_1 = n_t, n_2 = n_b)
    cohen_t_to_a <- calc_cohens_d(mean_1 = mean_t, mean_2 = mean_a, stddev_1 = stddev_t, stddev_2 = stddev_a, n_1 = n_t, n_2 = n_a)
    cohen_b_to_a <- calc_cohens_d(mean_1 = mean_b, mean_2 = mean_a, stddev_1 = stddev_b, stddev_2 = stddev_a, n_1 = n_b, n_2 = n_a)
    t$es_t_to_b[row_index] <- cohen_t_to_b
    t$es_t_to_a[row_index] <- cohen_t_to_a
    t$es_b_to_a[row_index] <- cohen_b_to_a
  }
  t
}

t <- get_effect_size_table() |> dplyr::select(outcome, es_t_to_b, es_t_to_a, es_b_to_a)
readr::write_lines(knitr::kable(t, digits = 2), "zhao_et_al_2026_effect_sizes.txt")
