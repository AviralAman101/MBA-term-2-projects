###############################################################################
# Statistics II - Group Project (reference solution)
# EMBA (Analytics), IIM Kashipur, AY 2026-27
# Group 7.  Running this script from start to end on food_outlets.csv
# reproduces every number, table and chart used in the report.
# Base R only (no extra packages needed).
# Outputs: tables (.tex) and figures (.png) are written to the folder "output".
###############################################################################

###############################################################################
# 0. SETUP: load data, keep own group, helper functions
###############################################################################
set.seed(2026)
outlets <- read.csv("food_outlets.csv", stringsAsFactors = TRUE)
my_data <- subset(outlets, group == 7)          # <- group number
nrow(my_data)
dir.create("output", showWarnings = FALSE)
alpha <- 0.05

# ---- helpers -----------------------------------------------------------------
fmt  <- function(x, k = 2) formatC(x, format = "f", digits = k, big.mark = "")
fp   <- function(p) ifelse(p < 0.0001, "<0.0001", formatC(p, format = "f", digits = 4))
# write a LaTeX tabular (booktabs) from a character matrix
write_tex <- function(df, file, align = NULL) {
  if (is.null(align)) align <- paste0("l", paste(rep("r", ncol(df) - 1), collapse = ""))
  con <- file(file, "w")
  writeLines(paste0("\\begin{tabular}{", align, "}\\toprule"), con)
  writeLines(paste0(paste(names(df), collapse = " & "), " \\\\ \\midrule"), con)
  for (i in seq_len(nrow(df)))
    writeLines(paste0(paste(df[i, ], collapse = " & "), " \\\\"), con)
  writeLines("\\bottomrule\\end{tabular}", con)
  close(con)
}
tex_esc <- function(x) gsub("_", "\\\\_", x)
# Brown-Forsythe / Levene test (median-centred) for equality of variances
levene <- function(y, g) {
  g <- factor(g); z <- abs(y - ave(y, g, FUN = median))
  a <- anova(lm(z ~ g))
  c(F = a$`F value`[1], df1 = a$Df[1], df2 = a$Df[2], p = a$`Pr(>F)`[1])
}
skew <- function(x) mean((x - mean(x))^3) / sd(x)^3
png_fig <- function(name, w = 1800, h = 1200) png(file.path("output", name), w, h, res = 220)
pal <- c("#1b6ca8", "#d1495b", "#2a9d8f", "#e9a23b", "#6a4c93", "#8d99ae")
res <- list()   # collects key numbers; printed at the end

###############################################################################
# DATA DESCRIPTION (page 3 of report)
###############################################################################
n_out <- nrow(my_data)
desc_num <- do.call(rbind, lapply(
  c("avg_order_value", "orders_per_day", "delivery_time", "menu_items",
    "years_on_platform", "food_rating", "delivery_rating", "overall_rating"),
  function(v) { x <- my_data[[v]]
    data.frame(Variable = tex_esc(v), Mean = fmt(mean(x)), SD = fmt(sd(x)),
               Min = fmt(min(x)), Median = fmt(median(x)), Max = fmt(max(x)),
               Skew = fmt(skew(x))) }))
write_tex(desc_num, "output/tab_desc_num.tex", "lrrrrrr")
cat("\n== Data description ==\n"); print(desc_num)
for (v in c("zone","cuisine","outlet_type","pure_veg","discount_offered")) {
  cat("\n", v, "\n"); print(table(my_data[[v]]))
}

###############################################################################
# QUESTION 1: ESTIMATION - 95% CI for mean orders per day by outlet type
###############################################################################
q1 <- do.call(rbind, lapply(levels(my_data$outlet_type), function(t) {
  x <- my_data$orders_per_day[my_data$outlet_type == t]
  n <- length(x); m <- mean(x); s <- sd(x); se <- s / sqrt(n)
  tc <- qt(0.975, n - 1)
  data.frame(type = t, n = n, mean = m, sd = s, se = se, tcrit = tc,
             lwr = m - tc * se, upr = m + tc * se, skew = skew(x))
}))
print(q1)
res$q1 <- q1
write_tex(data.frame(
  `Outlet type` = q1$type, n = q1$n, Mean = fmt(q1$mean), SD = fmt(q1$sd),
  SE = fmt(q1$se), `t crit` = fmt(q1$tcrit, 3),
  `Lower` = fmt(q1$lwr), `Upper` = fmt(q1$upr), `Width` = fmt(q1$upr - q1$lwr),
  check.names = FALSE), "output/tab_q1.tex", "lrrrrrrrr")

png_fig("fig_q1_ci.png", 1700, 1100)
par(mar = c(5, 5, 2, 1))
yl <- range(q1$lwr, q1$upr) + c(-2, 2)
plot(seq_len(3), q1$mean, ylim = yl, xlim = c(0.5, 3.5), pch = 19, cex = 1.6,
     col = pal[1:3], xaxt = "n", xlab = "Outlet type",
     ylab = "Mean orders per day (orders)", las = 1)
axis(1, 1:3, paste0(q1$type, "\n(n = ", q1$n, ")"), tick = FALSE, padj = 0.6)
arrows(1:3, q1$lwr, 1:3, q1$upr, angle = 90, code = 3, length = 0.1, lwd = 2.5, col = pal[1:3])
text(1:3 + 0.18, q1$mean, fmt(q1$mean, 1), cex = 0.85, adj = 0)
grid(nx = NA, ny = NULL)
dev.off()

###############################################################################
# QUESTION 2: HYPOTHESIS TESTS
###############################################################################
## ---- 2(a) one-sample t-test, H0: mu = 3.8  vs  H1: mu < 3.8 -----------------
t2a <- t.test(my_data$overall_rating, mu = 3.8, alternative = "less")
print(t2a); res$t2a <- t2a
res$d2a <- (mean(my_data$overall_rating) - 3.8) / sd(my_data$overall_rating)

## ---- 2(b) discount vs no discount: order value ------------------------------
disc  <- my_data$avg_order_value[my_data$discount_offered == "Yes"]
nodis <- my_data$avg_order_value[my_data$discount_offered == "No"]
lev2b <- levene(my_data$avg_order_value, my_data$discount_offered)
vt2b  <- var.test(disc, nodis)
print(lev2b); print(vt2b)
use_pooled <- lev2b["p"] > alpha           # decision rule: pooled only if variances look equal
t2b_welch  <- t.test(avg_order_value ~ discount_offered, data = my_data, var.equal = FALSE)
t2b_pooled <- t.test(avg_order_value ~ discount_offered, data = my_data, var.equal = TRUE)
t2b <- if (use_pooled) t2b_pooled else t2b_welch
print(t2b_welch); print(t2b_pooled)
res$t2b <- t2b; res$t2b_pooled <- t2b_pooled; res$t2b_welch <- t2b_welch
res$lev2b <- lev2b; res$vt2b <- vt2b; res$use_pooled <- use_pooled
res$wil2b <- wilcox.test(avg_order_value ~ discount_offered, data = my_data)  # robustness
res$t2b_log <- t.test(log(avg_order_value) ~ discount_offered, data = my_data)

png_fig("fig_q2b_box.png", 1500, 1100)
par(mar = c(5, 5, 2, 1))
boxplot(avg_order_value ~ discount_offered, data = my_data, col = pal[c(6, 1)],
        xlab = "Outlet offers a discount", ylab = "Average order value (Rs)", las = 1,
        outline = TRUE, pch = 20, cex = 0.5)
points(1:2, tapply(my_data$avg_order_value, my_data$discount_offered, mean),
       pch = 23, bg = "white", cex = 1.6)
dev.off()

## ---- 2(c) paired t-test: food vs delivery rating -----------------------------
t2c <- t.test(my_data$food_rating, my_data$delivery_rating, paired = TRUE)
print(t2c); res$t2c <- t2c
dif <- my_data$food_rating - my_data$delivery_rating
res$dif <- c(mean = mean(dif), sd = sd(dif), skew = skew(dif), sh = unname(shapiro.test(dif)$p.value))
res$wil2c <- wilcox.test(my_data$food_rating, my_data$delivery_rating, paired = TRUE)
res$d2c <- mean(dif) / sd(dif)

png_fig("fig_q2c_diff.png", 1500, 1100)
par(mar = c(5, 5, 2, 1))
hist(dif, breaks = 25, col = pal[1], border = "white", las = 1,
     main = "", xlab = "Food rating minus delivery rating (rating points)", ylab = "Number of outlets")
abline(v = 0, lwd = 2, lty = 2); abline(v = mean(dif), lwd = 2, col = pal[2])
legend("topright", c("No difference (0)", paste("Mean difference =", fmt(mean(dif), 3))),
       lty = c(2, 1), col = c("black", pal[2]), lwd = 2, bty = "n")
dev.off()

tab2 <- data.frame(
  Test = c("(a) One-sample t (left-tailed)",
           paste0("(b) Two-sample t (", ifelse(use_pooled, "pooled", "Welch"), ")"), "(c) Paired t"),
  Statistic = c(fmt(t2a$statistic, 3), fmt(t2b$statistic, 3), fmt(t2c$statistic, 3)),
  df = c(fmt(t2a$parameter, 0), fmt(t2b$parameter, ifelse(use_pooled, 0, 1)), fmt(t2c$parameter, 0)),
  `p-value` = c(fp(t2a$p.value), fp(t2b$p.value), fp(t2c$p.value)),
  check.names = FALSE)
tab2$Decision <- ifelse(c(t2a$p.value, t2b$p.value, t2c$p.value) < alpha, "Reject H0", "Do not reject H0")
write_tex(tab2, "output/tab_q2.tex", "lrrrl")

###############################################################################
# QUESTION 3: ANALYSIS OF VARIANCE
###############################################################################
## ---- 3(a) one-way ANOVA: order value across zones ---------------------------
a3 <- aov(avg_order_value ~ zone, data = my_data)
s3 <- summary(a3)[[1]]
print(s3)
res$s3 <- s3
res$lev3a <- levene(my_data$avg_order_value, my_data$zone)
res$sh3a  <- shapiro.test(residuals(a3))$p.value
res$skres3a <- skew(residuals(a3))
res$kw3a  <- kruskal.test(avg_order_value ~ zone, data = my_data)
res$a3log <- summary(aov(log(avg_order_value) ~ zone, data = my_data))[[1]]
zone_tab <- aggregate(avg_order_value ~ zone, my_data,
                      function(x) c(n = length(x), m = mean(x), s = sd(x)))
zone_tab <- do.call(data.frame, zone_tab); names(zone_tab) <- c("zone", "n", "mean", "sd")
zone_tab$zone <- levels(my_data$zone)[zone_tab$zone]  # aggregate() returned factor codes
print(zone_tab); res$zone_tab <- zone_tab
write_tex(data.frame(Zone = zone_tab$zone, n = zone_tab$n, Mean = fmt(zone_tab$mean),
                     SD = fmt(zone_tab$sd)), "output/tab_q3a_means.tex", "lrrr")
etasq <- s3$`Sum Sq`[1] / sum(s3$`Sum Sq`); res$etasq3a <- etasq
anova_tex <- data.frame(Source = c("Zone", "Residuals"), df = s3$Df,
                        `Sum Sq` = format(round(s3$`Sum Sq`), big.mark = ","),
                        `Mean Sq` = format(round(s3$`Mean Sq`), big.mark = ","),
                        F = c(fmt(s3$`F value`[1], 2), ""),
                        `p-value` = c(fp(s3$`Pr(>F)`[1]), ""), check.names = FALSE)
write_tex(anova_tex, "output/tab_q3a_anova.tex", "lrrrrr")

tk <- TukeyHSD(a3)$zone
print(tk); res$tk <- tk
tk_df <- data.frame(Pair = rownames(tk), Diff = fmt(tk[, 1]), Lower = fmt(tk[, 2]),
                    Upper = fmt(tk[, 3]), `Adj. p` = fp(tk[, 4]),
                    Sig = ifelse(tk[, 4] < alpha, "Yes", "No"), check.names = FALSE)
write_tex(tk_df, "output/tab_q3a_tukey.tex", "lrrrrl")

png_fig("fig_q3a_box.png", 1700, 1100)
par(mar = c(5, 5, 2, 1))
boxplot(avg_order_value ~ zone, data = my_data, col = pal[1:5], las = 1,
        xlab = "Zone of the city", ylab = "Average order value (Rs)", pch = 20, cex = 0.5)
points(1:5, tapply(my_data$avg_order_value, my_data$zone, mean), pch = 23, bg = "white", cex = 1.5)
dev.off()
png_fig("fig_q3a_tukey.png", 1700, 1200)
par(mar = c(6.5, 9, 3, 1))
plot(TukeyHSD(a3), las = 1, col = pal[1], sub = "")
mtext("Pairwise difference in mean order value (Rs)", 1, 5)
dev.off()

## ---- 3(b) two-way ANOVA with interaction ------------------------------------
my_data$outlet_type <- factor(my_data$outlet_type)
a3b_t1 <- anova(lm(avg_order_value ~ outlet_type * discount_offered, data = my_data))  # Type I
old <- options(contrasts = c("contr.sum", "contr.poly"))
m3b <- lm(avg_order_value ~ outlet_type * discount_offered, data = my_data)
a3b <- drop1(m3b, scope = ~ ., test = "F")                         # Type III (marginal) F tests
options(old)
print(a3b_t1); print(a3b)
res$a3b_t1 <- a3b_t1; res$a3b <- a3b
res$cell <- aggregate(avg_order_value ~ outlet_type + discount_offered, my_data,
                      function(x) c(n = length(x), m = mean(x)))
print(res$cell)
res$sh3b  <- shapiro.test(residuals(m3b))$p.value
res$lev3b <- levene(my_data$avg_order_value,
                    interaction(my_data$outlet_type, my_data$discount_offered))
# robustness: same model on log scale
res$a3b_log <- anova(lm(log(avg_order_value) ~ outlet_type * discount_offered, data = my_data))
# discount gap holding outlet type fixed (additive model)
res$disc_adj <- coef(lm(avg_order_value ~ outlet_type + discount_offered, data = my_data))
# marginal means
res$mm_type <- tapply(my_data$avg_order_value, my_data$outlet_type, mean)
res$mm_disc <- tapply(my_data$avg_order_value, my_data$discount_offered, mean)
res$tk3b <- TukeyHSD(aov(avg_order_value ~ outlet_type + discount_offered, data = my_data),
                     "outlet_type")$outlet_type
print(res$tk3b)

# Type III table
ss3 <- a3b[-1, ]
rn  <- c("Outlet type", "Discount offered", "Outlet type x Discount")
resid_df <- m3b$df.residual; resid_ss <- sum(residuals(m3b)^2)
tab3b <- data.frame(Source = c(rn, "Residuals"),
                    df = c(ss3$Df, resid_df),
                    `Sum Sq` = format(round(c(ss3$`Sum of Sq`, resid_ss)), big.mark = ","),
                    F = c(fmt(ss3$`F value`, 2), ""),
                    `p-value` = c(fp(ss3$`Pr(>F)`), ""), check.names = FALSE)
write_tex(tab3b, "output/tab_q3b_anova.tex", "lrrrr")
cm <- tapply(my_data$avg_order_value, list(my_data$outlet_type, my_data$discount_offered), mean)
cn <- table(my_data$outlet_type, my_data$discount_offered)
write_tex(data.frame(`Outlet type` = rownames(cm),
                     `No discount` = paste0(fmt(cm[, "No"], 1), " (n=", cn[, "No"], ")"),
                     `Discount` = paste0(fmt(cm[, "Yes"], 1), " (n=", cn[, "Yes"], ")"),
                     `Gap (Yes-No)` = fmt(cm[, "Yes"] - cm[, "No"], 1), check.names = FALSE),
          "output/tab_q3b_cells.tex", "lrrr")
res$cm <- cm

png_fig("fig_q3b_interaction.png", 1700, 1150)
par(mar = c(5, 5, 2, 1))
interaction.plot(my_data$outlet_type, my_data$discount_offered, my_data$avg_order_value,
                 fun = mean, type = "b", pch = c(19, 17), lwd = 2.5, col = pal[c(1, 2)], las = 1,
                 xlab = "Outlet type", ylab = "Mean order value (Rs)",
                 legend = FALSE)
legend("topright", c("No discount", "Discount offered"), pch = c(19, 17), lty = c(2, 1),
       lwd = 2.5, col = pal[c(1, 2)], bty = "n")
dev.off()

###############################################################################
# QUESTION 4: MULTIPLE LINEAR REGRESSION
###############################################################################
# Generalised VIF (Fox & Monette) computed from the model matrix
gvif <- function(m) {
  X <- model.matrix(m); asg <- attr(X, "assign"); trm <- attr(terms(m), "term.labels")
  R <- cor(X[, -1, drop = FALSE]); asg <- asg[-1]
  out <- sapply(seq_along(trm), function(i) {
    idx <- which(asg == i)
    det(R[idx, idx, drop = FALSE]) * det(R[-idx, -idx, drop = FALSE]) / det(R)
  })
  df <- sapply(seq_along(trm), function(i) sum(asg == i))
  data.frame(term = trm, GVIF = out, Df = df, adj = out^(1 / (2 * df)))
}
pretty_term <- function(x) {
  x <- sub("^outlet_type", "Outlet type: ", x); x <- sub("^cuisine", "Cuisine: ", x)
  x <- sub("^zone", "Zone: ", x); x <- sub("^pure_vegYes", "Pure vegetarian: Yes", x)
  x <- sub("^discount_offeredYes", "Discount offered: Yes", x)
  x <- sub("^delivery_time", "Delivery time (min)", x); x <- sub("^years_on_platform", "Years on platform", x)
  x <- sub("^orders_per_day", "Orders per day", x); x <- sub("^avg_order_value", "Avg. order value (Rs)", x)
  x <- sub("^\\(Intercept\\)", "Intercept", x); x }
coef_tex <- function(m, file, pct = FALSE, dg = 4) {
  s <- summary(m)$coefficients
  df <- data.frame(Term = pretty_term(rownames(s)),
                   Estimate = formatC(s[, 1], format = "f", digits = dg),
                   `Std. error` = formatC(s[, 2], format = "f", digits = dg),
                   t = fmt(s[, 3], 2), `p-value` = fp(s[, 4]), check.names = FALSE)
  al <- "lrrrr"
  if (pct) { df$`Effect on order value` <- c("--", paste0(sprintf("%+.1f", 100 * (exp(s[-1, 1]) - 1)), "\\%")); al <- "lrrrrr" }
  write_tex(df, file, al)
}

## ---- Model A: order value (log scale) ----------------------------------------
# Predictors: outlet_type, cuisine, zone, pure_veg, discount_offered (categorical)
#             years_on_platform (numeric)                    -> 6 predictors
# menu_items was screened out: GVIF ~6 with outlet_type (see gvif of 'mA_full') and not significant.
mA_full <- lm(log(avg_order_value) ~ outlet_type + cuisine + zone + pure_veg +
                discount_offered + menu_items + years_on_platform, data = my_data)
res$gA_full <- gvif(mA_full)
mA  <- lm(log(avg_order_value) ~ outlet_type + cuisine + zone + pure_veg +
            discount_offered + years_on_platform, data = my_data)
mA0 <- lm(avg_order_value ~ outlet_type + cuisine + zone + pure_veg +
            discount_offered + years_on_platform, data = my_data)  # raw scale, for comparison
print(summary(mA)); print(summary(mA0))
res$mA <- summary(mA); res$mA0 <- summary(mA0)
res$gA <- gvif(mA); print(res$gA)
res$skA <- c(raw = skew(residuals(mA0)), log = skew(residuals(mA)))
res$bpA <- {  # Breusch-Pagan (studentised, manual)
  e2 <- residuals(mA)^2; a <- summary(lm(e2 ~ fitted(mA)))
  n <- nobs(mA); stat <- n * a$r.squared; c(stat = stat, p = pchisq(stat, 1, lower.tail = FALSE)) }
coef_tex(mA, "output/tab_q4_modelA.tex", pct = TRUE)
res$ciA <- confint(mA)

## ---- Model B: overall rating ---------------------------------------------------
# Predictors: delivery_time, years_on_platform, orders_per_day, avg_order_value (numeric)
#             discount_offered, outlet_type (categorical)   -> 6 predictors
mB <- lm(overall_rating ~ delivery_time + years_on_platform + orders_per_day +
           avg_order_value + discount_offered + outlet_type, data = my_data)
print(summary(mB)); res$mB <- summary(mB)
res$gB <- gvif(mB); print(res$gB)
res$skB <- skew(residuals(mB))
res$bpB <- { e2 <- residuals(mB)^2; a <- summary(lm(e2 ~ fitted(mB))); n <- nobs(mB)
  stat <- n * a$r.squared; c(stat = stat, p = pchisq(stat, 1, lower.tail = FALSE)) }
res$shB <- shapiro.test(residuals(mB))$p.value
res$shA <- shapiro.test(residuals(mA))$p.value
coef_tex(mB, "output/tab_q4_modelB.tex", dg = 5)
res$ciB <- confint(mB)
# screening: do cuisine, zone, pure_veg, menu_items add anything to Model B?  (partial F test)
mB_full <- update(mB, . ~ . + cuisine + zone + pure_veg + menu_items)
res$screenB <- anova(mB, mB_full)

# model-level summary table
mod_sum <- function(m, nm) { s <- summary(m); f <- s$fstatistic
  data.frame(Model = nm, `Predictors (coefficients)` = paste0(length(attr(terms(m), "term.labels")), " (", length(coef(m)) - 1, ")"),
             `F (df1, df2)` = paste0(fmt(f[1], 2), " (", f[2], ", ", f[3], ")"),
             `p-value` = fp(pf(f[1], f[2], f[3], lower.tail = FALSE)),
             `R$^2$` = fmt(s$r.squared, 4), `Adj. R$^2$` = fmt(s$adj.r.squared, 4),
             RSE = formatC(s$sigma, format = "f", digits = 4), check.names = FALSE) }
write_tex(rbind(mod_sum(mA, "A: log(order value)"), mod_sum(mB, "B: overall rating")),
          "output/tab_q4_fit.tex", "llrrrrr")

# diagnostics plots
diag_png <- function(m, name) {
  png_fig(name, 2000, 1000); par(mfrow = c(1, 2), mar = c(5, 5, 3, 1))
  plot(fitted(m), residuals(m), pch = 20, cex = 0.5, col = "#1b6ca880", las = 1,
       xlab = "Fitted values", ylab = "Residuals", main = "Residuals vs fitted")
  abline(h = 0, lty = 2, lwd = 2, col = pal[2]); lines(lowess(fitted(m), residuals(m)), lwd = 2, col = pal[4])
  qqnorm(rstandard(m), pch = 20, cex = 0.5, col = "#1b6ca880", las = 1,
         xlab = "Theoretical quantiles", ylab = "Standardised residuals", main = "Normal Q-Q")
  qqline(rstandard(m), lwd = 2, col = pal[2]); dev.off()
}
diag_png(mA, "fig_q4_diag_A.png"); diag_png(mB, "fig_q4_diag_B.png")

## ---- 4(c) prediction for a typical outlet (Model A) ------------------------------
mode_of <- function(f) names(which.max(table(f)))
typ <- data.frame(
  outlet_type = factor(mode_of(my_data$outlet_type), levels = levels(my_data$outlet_type)),
  cuisine = factor(mode_of(my_data$cuisine), levels = levels(my_data$cuisine)),
  zone = factor(mode_of(my_data$zone), levels = levels(my_data$zone)),
  pure_veg = factor(mode_of(my_data$pure_veg), levels = levels(my_data$pure_veg)),
  discount_offered = factor(mode_of(my_data$discount_offered), levels = levels(my_data$discount_offered)),
  years_on_platform = round(median(my_data$years_on_platform), 1))
print(typ); res$typ <- typ
pr <- predict(mA, typ, interval = "prediction", level = 0.95)
pc <- predict(mA, typ, interval = "confidence", level = 0.95)
res$pred <- exp(pr); res$conf <- exp(pc); res$pred_log <- pr
print(exp(pr)); print(exp(pc))
# what-if scenarios for a new owner (change one thing at a time, relative to the typical outlet)
lv <- function(v, x) factor(x, levels = levels(my_data[[v]]))
flip <- function(v) lv(v, setdiff(levels(my_data[[v]]), as.character(typ[[v]])))   # the other level
alt_zone <- if (as.character(typ$zone) == "Central") "East" else "Central"
sc <- list(
  "Typical outlet (baseline)" = typ,
  "Switch to Cloud Kitchen" = transform(typ, outlet_type = lv("outlet_type", "Cloud Kitchen")),
  "Switch to Chain" = transform(typ, outlet_type = lv("outlet_type", "Chain")))
sc[[ifelse(typ$discount_offered == "Yes", "Drop the discount", "Offer a discount")]] <-
  transform(typ, discount_offered = flip("discount_offered"))
sc[[ifelse(typ$pure_veg == "No", "Pure vegetarian", "Not pure vegetarian")]] <-
  transform(typ, pure_veg = flip("pure_veg"))
sc[["Biryani cuisine"]] <- transform(typ, cuisine = lv("cuisine", "Biryani"))
sc[[paste(alt_zone, "zone")]] <- transform(typ, zone = lv("zone", alt_zone))
scen <- do.call(rbind, lapply(names(sc), function(n) { p <- exp(predict(mA, sc[[n]], interval = "prediction"))
  data.frame(Scenario = n, Predicted = fmt(p[1], 0), Lower = fmt(p[2], 0), Upper = fmt(p[3], 0)) }))
write_tex(scen, "output/tab_q4_scen.tex", "lrrr"); print(scen)
res$scen <- scen
# coverage check of the prediction interval (sanity): share of outlets inside own 95% PI
pi_all <- exp(predict(mA, my_data, interval = "prediction"))
res$cover <- mean(my_data$avg_order_value >= pi_all[, "lwr"] & my_data$avg_order_value <= pi_all[, "upr"])

###############################################################################
# PRINT KEY RESULTS (used when writing the report)
###############################################################################
sink("output/key_results.txt"); print(res); sink()
cat("\nDone. Tables/figures are in the 'output' folder.\n")
