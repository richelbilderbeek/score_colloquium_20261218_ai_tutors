#!/bin/env Rscript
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
    ai_mean, ai_low, ai_high,
    blended_mean, blended_low, blended_high,
    traditional_mean, traditional_low, traditional_high
  )
}
testthat::expect_no_error(get_wide_data())
testthat::expect_equal(
  names(get_wide_data()),
  c(
    "outcome",
    "ai_mean", "ai_low", "ai_high",
    "blended_mean", "blended_low", "blended_high",
    "traditional_mean", "traditional_low", "traditional_high"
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

t_traditional_to_ai <- get_tidy_data() |>
  dplyr::filter(measurement == "mean") |>
  dplyr::filter(group != "blended") |>
  tidyr::pivot_wider(names_from = group, values_from = value)
t_traditional_to_ai$increase <- (t_traditional_to_ai$ai - t_traditional_to_ai$traditional) / t_traditional_to_ai$traditional
t_traditional_to_ai$increase_percentage <- t_traditional_to_ai$increase * 100.0
t_traditional_to_ai |> dplyr::select(outcome, increase_percentage)

t_traditional_to_blended <- get_tidy_data() |>
  dplyr::filter(measurement == "mean") |>
  dplyr::filter(group != "ai") |>
  tidyr::pivot_wider(names_from = group, values_from = value)
t_traditional_to_blended$increase <- (t_traditional_to_blended$blended - t_traditional_to_blended$traditional) / t_traditional_to_blended$traditional
t_traditional_to_blended$increase_percentage <- t_traditional_to_blended$increase * 100.0
t_traditional_to_blended |> dplyr::select(outcome, increase_percentage)


