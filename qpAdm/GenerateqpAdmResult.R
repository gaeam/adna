library(dplyr)
library(tidyr)
library(readr)

# ============================================================
# 1. Read the three qpAdm result files
# ============================================================

weights <- read.delim(
    "qpadm_L7369_weights.txt",
    header = TRUE,
    stringsAsFactors = FALSE,
    check.names = FALSE
)

rankdrop <- read.delim(
    "qpadm_L7369_rankdrop.txt",
    header = TRUE,
    stringsAsFactors = FALSE,
    check.names = FALSE
)

popdrop <- read.delim(
    "qpadm_L7369_popdrop.txt",
    header = TRUE,
    stringsAsFactors = FALSE,
    check.names = FALSE
)


# ============================================================
# 2. Get model-level P value from rankdrop
# ============================================================

# rankdrop contains multiple rows for some models.
# We want the row corresponding to the actual model,
# i.e. the row with the highest f4rank for each model.

rank_summary <- rankdrop %>%
    group_by(model) %>%
    slice_max(order_by = f4rank, n = 1, with_ties = FALSE) %>%
    ungroup() %>%
    select(
        model,
        f4rank,
        dof,
        chisq,
        p
    )


# ============================================================
# 3. Determine number of sources (1-way / 2-way / 3-way)
# ============================================================

weight_summary <- weights %>%
    group_by(model) %>%
    arrange(model) %>%
    mutate(
        source_number = row_number()
    ) %>%
    ungroup()


# ============================================================
# 4. Make source names into source1/source2/source3
# ============================================================

source_table <- weight_summary %>%
    select(model, source_number, left) %>%
    pivot_wider(
        names_from = source_number,
        values_from = left,
        names_prefix = "source"
    )


# ============================================================
# 5. Make weights into weight1/weight2/weight3
# ============================================================

weight_table <- weight_summary %>%
    select(model, source_number, weight) %>%
    pivot_wider(
        names_from = source_number,
        values_from = weight,
        names_prefix = "weight"
    )


# ============================================================
# 6. Make SE into se1/se2/se3
# ============================================================

se_table <- weight_summary %>%
    select(model, source_number, se) %>%
    pivot_wider(
        names_from = source_number,
        values_from = se,
        names_prefix = "se"
    )


# ============================================================
# 7. Combine everything
# ============================================================

# ============================================================
# 7. Combine everything
# ============================================================

qpadm_summary <- rank_summary %>%
    left_join(source_table, by = "model") %>%
    left_join(weight_table, by = "model") %>%
    left_join(se_table, by = "model") %>%
    mutate(
        nway = case_when(
            !is.na(source3) ~ 3,
            !is.na(source2) ~ 2,
            !is.na(source1) ~ 1
        ),

        # ----------------------------------------------------
        # 1. Model supported by qpAdm P value
        # ----------------------------------------------------
        model_supported = p > 0.05,

        # ----------------------------------------------------
        # 2. Check whether weights are between 0 and 1
        # ----------------------------------------------------
        weights_feasible =
            ifelse(
                nway == 1,
                weight1 >= 0 & weight1 <= 1,
                ifelse(
                    nway == 2,
                    weight1 >= 0 & weight1 <= 1 &
                    weight2 >= 0 & weight2 <= 1,
                    weight1 >= 0 & weight1 <= 1 &
                    weight2 >= 0 & weight2 <= 1 &
                    weight3 >= 0 & weight3 <= 1
                )
            ),

        # ----------------------------------------------------
        # 3. Check whether |weight| > |2 * SE|
        # ----------------------------------------------------
        model_pass = case_when(
            nway == 1 ~
                abs(weight1) > abs(2 * se1),

            nway == 2 ~
                abs(weight1) > abs(2 * se1) &
                abs(weight2) > abs(2 * se2),

            nway == 3 ~
                abs(weight1) > abs(2 * se1) &
                abs(weight2) > abs(2 * se2) &
                abs(weight3) > abs(2 * se3),

            TRUE ~ FALSE
        )
    ) %>%

    # --------------------------------------------------------
    # 4. Overall pass
    # --------------------------------------------------------
    mutate(
        overall_pass =
            model_supported &
            weights_feasible &
            model_pass
    ) %>%

    select(
        model,
        nway,
        source1,
        source2,
        source3,
        weight1,
        weight2,
        weight3,
        se1,
        se2,
        se3,
        p,
        f4rank,
        dof,
        chisq,
        model_supported,
        weights_feasible,
        model_pass,
        overall_pass
    ) %>%
    arrange(nway, model)


# ============================================================
# 8. Write final summary table
# ============================================================

write.table(
    qpadm_summary,
    file = "qpadm_L7369_summary.txt",
    sep = "\t",
    quote = FALSE,
    row.names = FALSE,
    na = "NA"
)


# ============================================================
# 9. Print summary
# ============================================================

cat("\n========================================\n")
cat("qpAdm summary generated!\n")
cat("========================================\n")
cat("Output file:\n")
cat("qpadm_L7369_summary.txt\n\n")

cat("Total models:", nrow(qpadm_summary), "\n")
cat("Supported models (P > 0.05):",
    sum(qpadm_summary$model_supported, na.rm = TRUE), "\n")
cat("Models with feasible weights:",
    sum(qpadm_summary$weights_feasible, na.rm = TRUE), "\n")
cat("Models passing |weight| > 2SE:",
    sum(qpadm_summary$model_pass, na.rm = TRUE), "\n")
cat("Overall passing models:",
    sum(qpadm_summary$overall_pass, na.rm = TRUE), "\n")
cat("========================================\n")

print(qpadm_summary)
