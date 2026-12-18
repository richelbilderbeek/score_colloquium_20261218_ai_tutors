#!/bin/env Rscript
t <- readr::read_csv(
  file = "n_people_per_event.csv",
  col_types = readr::cols(
    date = readr::col_date(format = "%Y%m%d"),
    n = readr::col_integer()
  )
)

ggplot2::ggplot(t, ggplot2::aes(x = date, y = n)) +
  ggplot2::geom_line() +
  ggplot2::geom_point() +
  ggplot2::scale_y_continuous(
    "Number of people",
    breaks = seq(0, max(t$n)),
    limits = c(0, max(t$n))
  ) +
  ggplot2::labs(
    title = "Number of people per event"
  )
ggplot2::ggsave("n_people_per_event.svg", width = 5, height = 3)
