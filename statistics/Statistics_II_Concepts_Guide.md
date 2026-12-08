# Statistics II Group Project: Concepts Guide (with Group 7 findings)

A plain-language guide to the ideas behind each question of the food-outlet project (estimation, hypothesis tests, ANOVA, regression). Examples use the outlet data from the reference solutions.

---

## 0. Foundations used everywhere

| Term | Meaning | Example from the data |
|---|---|---|
| Population vs sample | The population is every outlet; the sample is the outlets we have data for. | 1,450 outlets in one group |
| Mean (x̄) | Average of the sample. It is only an *estimate* of the true mean. | Chains: 44.17 orders/day |
| Standard deviation (s) | Typical spread of individual outlets around the mean. | 31.82 orders |
| Standard error (SE = s / √n) | How much the *sample mean* wobbles between samples. Smaller with more data. | 1.84 |
| Skewness | How lopsided a distribution is. Positive means a long right tail. | Order value: about 1.1 to 1.3 |
| Degrees of freedom (df) | Roughly, the amount of independent information left after estimating parameters. | n − 1 for a single mean |
| Central limit theorem (CLT) | With enough data, the *sample mean* is roughly normal even if the raw data are not. | Why skewed order data still works at n of 300 or more |
| α (alpha) | The risk of a false alarm we accept: 0.05 here. | Used in every test |

---

## 1. Question 1: Estimation (confidence intervals)

**Question asked:** What is the mean number of orders per day for each outlet type, and how precisely do we know it?

### The formula
**CI = x̄ ± t_critical × SE**

### The critical t-value
- It is a *position on the t-curve* with 2.5% of the area beyond it in each tail. In R: `qt(0.975, n - 1)`.
- The 5% of allowed error is split in two (2.5% + 2.5%) because the truth could lie either above or below our estimate.
- It converts "95% confident" into "stretch this many standard errors".

### Why t and not the normal curve (1.96)?
We estimate the spread from the same sample, which adds uncertainty. The t-curve has fatter tails to pay for that.

| Sample size | Critical value |
|---|---|
| n = 5 | 2.776 |
| n = 30 | 2.045 |
| n = 300 | 1.968 |
| n = ∞ (normal) | 1.960 |

### What controls the width
- More data (n) gives a narrower interval.
- More variation (s) gives a wider interval.
- Higher confidence (99%) gives a wider interval.

### How to read it
- **Correct:** "We are 95% confident the true mean lies between L and U." The 95% describes the *method* over repeated samples.
- **Incorrect:** "95% of outlets fall between L and U." Individual outlets vary far more than the mean does.
- Non-overlapping intervals suggest a real difference. Overlapping intervals mean the data cannot separate the groups. This is only a rough guide; ANOVA (Q3) tests it formally.

### Assumptions
1. Independent observations.
2. The sample mean is approximately normal (CLT, which is reliable at n of about 300 even with skewed data).

### Our findings (Group 7, 1,491 outlets)

| Outlet type | n | Mean orders/day | 95% CI | Width |
|---|---|---|---|---|
| Chain | 311 | 43.4 | 39.9 to 47.0 | 7.0 |
| Cloud Kitchen | 469 | 45.0 | 42.0 to 48.1 | 6.0 |
| Dine-in | 711 | 36.9 | 34.9 to 39.0 | 4.1 |

- Critical t was about 1.97 for every type, because each group has 300+ outlets.
- Cloud Kitchens and Chains overlap heavily, so the data cannot separate them.
- Dine-in sits clearly below both (its upper limit, 39.0, is under the Cloud Kitchen lower limit and just under the Chain lower limit, 39.9).
- Dine-in has the narrowest interval because it has the most outlets and the least variation.
- **Business reading:** Dine-in outlets get roughly 6.5 to 8 fewer orders a day than the other two types.

---

## 2. Question 2: Hypothesis testing

**Core logic:** Assume a "nothing special" claim (H₀). Ask how surprising our data would be if H₀ were true. If very surprising, reject H₀.

### The pieces
| Piece | Meaning |
|---|---|
| H₀ (null) | The default claim, e.g. "true mean rating = 3.8" |
| H₁ (alternative) | What we suspect, e.g. "true mean rating < 3.8" |
| Test statistic (t) | (observed − claimed) ÷ SE: how many standard errors away we are |
| p-value | Probability of a result at least this extreme if H₀ were true |
| Decision | If p < α (0.05), reject H₀. Otherwise "do not reject" (never "accept H₀") |

### One-tailed vs two-tailed
- **Two-tailed:** "is it different?" The 5% is split 2.5% per tail.
- **One-tailed:** "is it below/above?" The full 5% sits in one tail.
- Choose from the business question *before* seeing the data.

### Statistical vs practical significance
With large samples, tiny gaps become "significant". Always report the **effect size** (e.g. Cohen's d) and ask whether the difference matters in business terms.

### 2(a) One-sample t-test
- **Compares** one sample mean with a fixed target (3.8).
- **H₀:** μ = 3.8. **H₁:** μ < 3.8 (left-tailed).
- Reads: if the sample mean is far below 3.8 in standard-error terms, reject.

### 2(b) Two independent groups (discount vs no discount)
- **Compares** the means of two separate groups. The test statistic is the difference in means divided by the SE of that difference.
- **Pooled t-test:** assumes equal variances in both groups; slightly more powerful when that holds.
- **Welch t-test:** does not assume equal variances; the safer default.
- **Levene / Brown–Forsythe test:** checks equal variances. If p < 0.05, variances differ, so use Welch.
- **Robustness checks:** Wilcoxon rank-sum test (uses ranks, not means) and a t-test on log values (reduces skew). If all agree, the conclusion is trustworthy.
- **Caution (confounding):** the difference does not prove the discount *causes* the gap. Another factor, such as outlet type, may drive both. Q3(b) separates them.

### 2(c) Paired t-test (food vs delivery rating)
- The two ratings belong to the *same outlet*, so they are paired, not independent.
- Compute each outlet's difference (food − delivery), then run a one-sample t-test of those differences against 0.
- Pairing removes outlet-level differences (some outlets are simply better overall) and gives a more sensitive test.
- Backup check: Wilcoxon signed-rank test.

### Reporting checklist for every test
1. State H₀ and H₁.
2. Check assumptions.
3. Give the statistic, df and p-value.
4. Decide: reject or not.
5. Translate into a business statement, including how big the effect is.

### Our findings (Group 7)

| Test | Result | Decision |
|---|---|---|
| (a) One-sample t, H1: mean < 3.8 | Mean 3.750; t = -6.256, df = 1490, p = 2.6e-10; Cohen's d = -0.16 | Reject H0 |
| (b) Two-sample t (pooled) | No discount Rs 384.48 vs discount Rs 322.59; t = 7.974, df = 1489, p = 3.0e-15; 95% CI of the difference Rs 46.7 to 77.1 | Reject H0 |
| (c) Paired t, food vs delivery | Mean difference 0.339; t = 29.281, df = 1490, p < 2.2e-16; 95% CI 0.316 to 0.362; d = 0.76 | Reject H0 |

- **(a)** The mean rating is below target, but only by about 0.05 points. Statistically real, practically small.
- **(b)** Levene p = 0.088 and the variance-ratio test p = 0.098, so equal variances were plausible and the pooled test was used. Welch gave the same answer (t = 7.924, p = 4.7e-15). Wilcoxon and the log-scale test agreed.
  - Discounting outlets have about Rs 62 lower order value.
  - Discounting is more common among Cloud Kitchens (69%) and Chains (59%) than Dine-in (45%), so outlet type may be mixed up with the discount effect. Q3(b) separates them.
- **(c)** Food is rated about 0.34 points higher than delivery, a large effect. Delivery is the weaker part of the experience.

---

## 3. Question 3: Analysis of variance (ANOVA)

**Why not just run many t-tests?** Comparing 5 zones needs 10 pairwise tests. Each test carries a 5% false-alarm risk, so the overall risk of at least one false alarm balloons. ANOVA asks one overall question first.

### 3(a) One-way ANOVA (order value across zones)
- **H₀:** all zone means are equal. **H₁:** at least one differs.
- **Idea:** compare variation *between* zone means to variation *within* zones.
- **F statistic = between-group variation ÷ within-group variation.** A large F means group means differ more than random scatter explains.
- **η² (eta squared):** share of total variation explained by the factor (e.g. 3.6%). Significant does not mean large.
- **Assumptions:** independence; equal variances (Levene); roughly normal residuals. ANOVA is fairly robust with big, similar-sized groups.
- **Robustness checks:** Kruskal–Wallis (rank-based) and ANOVA on log values.

### Post-hoc: Tukey's HSD
- A significant F only says "some zones differ". Tukey compares every pair while holding the *overall* false-alarm rate at 5%.
- Read the adjusted p-value and the interval for each pair. An interval that excludes 0 means that pair differs.

### 3(b) Two-way ANOVA with interaction (outlet type × discount)
- Tests three things at once: effect of outlet type, effect of discount, and their **interaction**.
- **Interaction:** does the effect of one factor depend on the level of the other? (Does a discount change order value differently for Cloud Kitchens than for Chains?) On an interaction plot, parallel lines mean no interaction.
- **Order of interpretation:** check the interaction *first*. If it is significant, main effects cannot be read on their own. If not, interpret the main effects.
- **Main effect:** the average effect of one factor, ignoring the other.
- **Type I vs Type III sums of squares:** when group sizes are unequal (unbalanced design), results can depend on the order factors are entered under Type I. Type III (marginal) tests do not, so we report them.
- **Confounding resolved:** because outlet type is now in the model, the discount effect is measured *within* outlet types.

### Our findings (Group 7)

**3(a) One-way ANOVA, order value by zone**
- F(4, 1486) = 10.32, p = 3.1e-8, so reject H0. Zone explains only 2.7% of the variation (eta squared = 0.027).
- Variances were similar (Levene p = 0.115). Residuals were right-skewed, but Kruskal-Wallis (p = 1.0e-9) and the log-scale ANOVA (p = 1.7e-9) agreed.

| Zone | n | Mean order value (Rs) |
|---|---|---|
| Central | 388 | 380.0 |
| South | 222 | 367.4 |
| West | 297 | 347.8 |
| North | 333 | 339.9 |
| East | 251 | 306.3 |

- Tukey found five significant pairs: Central above East (+74), North (+40) and West (+32, borderline at p = 0.044); South above East (+61); West above East (+42).
- North versus East was borderline (p = 0.058). South versus Central was not significant.
- **Business reading:** East has the lowest order values, so it has the most room for order-value promotions.

**3(b) Two-way ANOVA, outlet type x discount (Type III)**

| Source | F | p |
|---|---|---|
| Outlet type | 91.98 (df 2, 1485) | < 0.0001 |
| Discount | 42.60 (df 1, 1485) | < 0.0001 |
| Interaction | 0.70 (df 2, 1485) | 0.496 |

- The interaction is not significant, so we read the main effects. The discount gap is similar across types: about Rs 48 (Chain), Rs 64 (Cloud Kitchen) and Rs 43 (Dine-in). The log-scale interaction p was 0.087, still not significant.
- Outlet type means: Chain Rs 425, Dine-in Rs 367, Cloud Kitchen Rs 275 (all pairs differ).
- Discounting lowers order value by about Rs 62 raw, shrinking to about Rs 50 once outlet type is held fixed.
- The design is unbalanced (cell sizes 129 to 392), which is why Type III tests were used.

---

## 4. Question 4: Multiple linear regression

**Idea:** predict a numeric outcome from several inputs at once, and measure each input's effect while *holding the others fixed*.

**Model:** y = b₀ + b₁x₁ + b₂x₂ + … + error

### Handling categorical predictors
A category with k levels becomes k − 1 yes/no (dummy) variables. One level is the **reference category** and each coefficient is a comparison against it (e.g. "Cloud Kitchen vs Chain").

### Interpreting the output
| Output | Meaning |
|---|---|
| Coefficient (b) | Change in the outcome for a one-unit rise in x, others held fixed |
| Standard error / t / p | Is this coefficient distinguishable from 0? (t-test per coefficient) |
| Overall F test | Do the predictors *jointly* explain anything? |
| R² | Share of variation explained (0 to 1) |
| Adjusted R² | R² penalised for the number of predictors; guards against overfitting |
| Residual standard error (RSE) | Typical size of a prediction error, in the outcome's units |

### Log transformation (Model A)
- Order value is right-skewed and its residuals were skewed. Modelling **ln(order value)** fixes the residual shape.
- Coefficients become approximate **percentage effects**: effect = 100 × (e^b − 1)%.
- Predictions are back-transformed with `exp()`, giving a typical (median-type) value, not the arithmetic mean.
- R² values from a log model and a raw model are not comparable.

### Choosing predictors (justification matters)
- Use variables that make business sense *before* the outcome (e.g. outlet type, cuisine, zone for order value).
- Avoid outcomes or near-duplicates of the response (ratings should not predict overall rating).
- **Multicollinearity:** predictors that overlap (e.g. menu items vs outlet type) make coefficients unstable. Check with **VIF/GVIF**; values near 1 are fine, above about 5 is a concern.
- **Block test (partial F):** tests whether a group of dropped variables adds anything.

### Diagnostics (is the model trustworthy?)
| Check | What to look for |
|---|---|
| Residuals vs fitted | No pattern, even spread (homoscedasticity). Breusch–Pagan test backs this up. |
| Normal Q–Q plot | Points near the line (normal residuals). Shapiro–Wilk test backs this up. |
| VIF / GVIF | Low values (no collinearity). |

### Prediction (4c)
- **Confidence interval for the mean:** range for the *average* of all outlets with those features (narrow).
- **Prediction interval:** range for a *single new outlet* (wide), because it adds individual outlet-to-outlet variation on top of model uncertainty.
- Use a prediction interval when forecasting one outlet.
- **Association, not causation:** the model describes how existing outlets differ. It does not prove that changing a feature will change an outlet's order value.

### Our findings (Group 7)

**Model fit**

| | Model A: ln(order value) | Model B: overall rating |
|---|---|---|
| Predictors (coefficients) | 6 (14) | 6 (7) |
| Overall F | 79.68 (14, 1476), p < 0.0001 | 43.44 (7, 1483), p < 0.0001 |
| R-squared / adjusted | 0.431 / 0.425 | 0.170 / 0.166 |
| Residual standard error | 0.319 (about 32% error) | 0.282 rating points |
| Max GVIF | 1.39 | 1.25 |
| Breusch-Pagan p / Shapiro p | 0.85 / 0.64 | 0.36 / 0.17 |

**Model A (order value, percentage effects)**
- Reference: Chain, Biryani, Central, non-veg, no discount.
- Cloud Kitchen -34%, Dine-in -14%.
- Cuisine vs Biryani: Fast Food -42%, Desserts -38%, South Indian -33%, Chinese -21%, North Indian -16%.
- Zone vs Central: East -19%, North -10.5%, West -8%.
- Pure vegetarian -6%, discount -14%.
- Not significant: South zone (p = 0.46) and years on platform (p = 0.75).
- Baseline (intercept) order value is about Rs 640.
- Order value was modelled on the log scale because the raw residuals were skewed (1.16 vs 0.02 on the log scale).
- Menu items was dropped because it overlaps with outlet type (GVIF about 6).

**Model B (overall rating)**
- Each extra minute of delivery time: -0.0093 rating points (10 minutes slower: -0.093).
- Each extra year on platform: +0.011.
- 10 more orders per day: +0.019.
- Rs 100 higher order value: +0.040.
- Dine-in vs Chain: -0.088.
- Not significant: discount (p = 0.40) and Cloud Kitchen (p = 0.077).
- The low R-squared is expected, because food and delivery ratings were excluded by design.
- Cuisine, zone, pure veg and menu items added little (partial F p = 0.069).

**4(c) Prediction for a typical outlet** (Dine-in, North Indian, Central zone, non-veg, with discount, 3.8 years)
- Predicted order value: **Rs 400**.
- 95% prediction interval for one outlet: **Rs 213 to 749**.
- 95% confidence interval for the average of such outlets: Rs 380 to 421.
- In-sample coverage of the prediction interval: 95.0%.

| Scenario (one change from the typical outlet) | Predicted (Rs) |
|---|---|
| Typical outlet | 400 |
| Cloud Kitchen | 307 |
| Chain | 463 |
| Drop the discount | 465 |
| Pure vegetarian | 377 |
| Biryani cuisine | 474 |
| East zone | 323 |

---

## 5. Which tool for which situation

| Situation | Tool |
|---|---|
| Estimate a mean with its uncertainty | t confidence interval |
| One mean vs a fixed target | One-sample t-test |
| Two independent groups | Two-sample t-test (pooled or Welch) |
| Two measurements on the same unit | Paired t-test |
| Three or more groups | One-way ANOVA, then Tukey |
| Two factors, possible interaction | Two-way ANOVA |
| Outcome driven by several inputs | Multiple regression |
| Equal-variance check | Levene / Brown–Forsythe |
| Normality worry | Large n (CLT), plus Wilcoxon / Kruskal–Wallis as a backup |

## 6. Assumptions at a glance

| Method | Independence | Normality | Equal variance |
|---|---|---|---|
| t interval / one-sample / paired t | Yes | Mean (CLT) | n/a |
| Pooled two-sample t | Yes | Mean (CLT) | Yes |
| Welch t | Yes | Mean (CLT) | No |
| ANOVA | Yes | Residuals | Yes |
| Regression | Yes | Residuals | Yes (constant spread) |

## 7. Common mistakes to avoid
- Saying "accept H₀". Use "do not reject".
- Treating a significant result as a large one. Report effect sizes.
- Reading a confidence interval as "95% of outlets".
- Reading main effects when the interaction is significant.
- Using independent-sample tests on paired data.
- Claiming cause and effect from observational data.
- Comparing R² across models with different responses (raw vs log).
