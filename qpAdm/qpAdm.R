library(admixtools)
library(future)
library(dplyr)
library(purrr)

options(future.globals.maxSize = 5e9)

plan(sequential)

# ============================================================
# 1. Read leftright list
# ============================================================

leftright <- readLines("leftright.L7369.list")
rightfix <- readLines("rightfix.list")

# ============================================================
# 2. Define rotate_models_3way()
# ============================================================

rotate_models_3way <- function(leftright, target, rightfix = NULL) {

    maxleft <- min(
        3,
        length(leftright),
        floor((length(leftright) + length(rightfix) - 1) / 2)
    )

    left <- purrr::map(
        1:maxleft,
        ~combn(leftright, ., simplify = FALSE)
    ) %>%
        purrr::flatten()

    right <- purrr::map(
        left,
        ~setdiff(leftright, .)
    )

    models <- tibble::tibble(
        left = left,
        right = right
    ) %>%
        dplyr::rowwise() %>%
        dplyr::mutate(
            right = list(c(right, rightfix)),
            target = target
        ) %>%
        dplyr::ungroup()

    models
}


# ============================================================
# 3. Generate qpAdm 3-way models 
# ============================================================

models <- rotate_models_3way(
    leftright = leftright,
    target = "L7369_GBSL_BA_Tibet_3.6-3k",
    rightfix = rightfix
)

cat("Number of models:", nrow(models), "\n")
cat("Maximum number of left pops:",
    max(sapply(models$left, length)), "\n")


# ============================================================
# 4. Run qpAdm
# ============================================================

qpadm <- qpadm_multi(
    data = "own11.agoat71.abezoar8.sheep3.GGVD226.capra15.commonsnp",
    models = models,
    allsnps = TRUE,
    auto_only = FALSE
)


# ============================================================
# 5. Extract weights
# ============================================================

qpadm_weights <- qpadm %>%
    map("weights") %>%
    bind_rows(.id = "model")

write.table(
    qpadm_weights,
    file = "qpadm_L7369_weights.txt",
    sep = "\t",
    quote = FALSE,
    row.names = FALSE
)


# ============================================================
# 6. Extract rankdrop
# ============================================================

qpadm_rankdrop <- qpadm %>%
    map("rankdrop") %>%
    bind_rows(.id = "model")

write.table(
    qpadm_rankdrop,
    file = "qpadm_L7369_rankdrop.txt",
    sep = "\t",
    quote = FALSE,
    row.names = FALSE
)


# ============================================================
# 7. Extract popdrop
# ============================================================

qpadm_popdrop <- qpadm %>%
    map("popdrop") %>%
    bind_rows(.id = "model")

write.table(
    qpadm_popdrop,
    file = "qpadm_L7369_popdrop.txt",
    sep = "\t",
    quote = FALSE,
    row.names = FALSE
)


# ============================================================
# 8. Print summary
# ============================================================

cat("\n========================================\n")
cat("qpAdm analysis finished!\n")
cat("========================================\n")
cat("Total models:", length(qpadm), "\n")
cat("1-3 way models:", nrow(models), "\n\n")

cat("Output files:\n")
cat("  qpadm_L7369_weights.txt\n")
cat("  qpadm_L7369_rankdrop.txt\n")
cat("  qpadm_L7369_popdrop.txt\n")
cat("========================================\n")
