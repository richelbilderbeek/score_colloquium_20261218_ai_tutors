#!/bin/env Rscript

# Analyses data from https://github.com/obastani/GenAICanHarmLearning

repo_folder <- "~/GitHubs/GenAICanHarmLearning"
data_relative_path <- "main_regressions/final_data.csv"
data_full_path <- paste0(repo_folder, "/", data_relative_path)
t <- readr::read_csv(data_full_path)
t$Part2Tot
t$Part3Tot
t$`Treatment arm`
t$GPTBase
t$GPTTutor
are_same <- (t$`Treatment arm` == "vanilla") == (t$GPTBase == 1)
all(are_same == TRUE)
are_same <- (t$`Treatment arm` == "augmented") == (t$GPTTutor == 1)
all(are_same == TRUE)
are_same <- (t$`Treatment arm` == "control") == (t$GPTBase == 0 & t$GPTTutor == 0)
all(are_same == TRUE)

grades <- t |> dplyr::select(`Treatment arm`, Part2Tot, Part3Tot)
names(grades) <- c("treatment", "grade_2", "grade_3")
grades <- grades |> tidyr::pivot_longer(!treatment)
names(grades) <- c("treatment", "test", "grade")
grades$test <- as.numeric(stringr::str_match(grades$test, "[[:digit:]]")[, 1])
ggplot2::ggplot(
  grades,
  ggplot2::aes(x = treatment, y = grade)
) + ggplot2::geom_violin(adjust = 1.0) +
  ggplot2::geom_boxplot(width = 0.1) +
  ggplot2::facet_grid(. ~ test) +
  ggplot2::stat_summary(
    ggplot2::aes(label = round(ggplot2::after_stat(y), 3)),
    fun = mean,
    geom = "label",
    vjust = -3
  )

ggplot2::ggsave("obastani_et_al_2025_grades.svg")

summarized_grades <- grades |> dplyr::group_by(treatment, test) |>dplyr::summarise(mean_grade = mean(grade))

readr::write_lines(knitr::kable(summarized_grades, digits = 3), "obastani_et_al_2025_grades.txt")

