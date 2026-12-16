# Tail Dependence Between U.S. High-Yield Credit and Equities

**Copula-GARCH evidence and risk-management implications**

Do junk-bond spreads and the S&P 500 crash *together* more often than a normal (Gaussian) model would predict? This project measures that joint downside risk with a two-step copula-GARCH model on 20 years of daily data.

Final project for Financial Statistics at Columbia University (Yun-Chen (Kathryn) Lee and Hien Pham).

## Key findings

| | |
|---|---|
| Sample | Jan 2006 – Oct 2026, **5,206 daily observations** |
| Kendall's tau (overall dependence) | **0.335** |
| Best copula (AIC and BIC) | **Student-t**: rho = 0.503, nu = 7.86 |
| Gaussian copula | Rejected: it has zero tail dependence, so it understates joint crashes |
| Clayton copula | Captures the lower-tail asymmetry but has the worst overall fit |

The Student-t copula's finite degrees of freedom imply non-zero tail dependence: large equity sell-offs and large spread widenings arrive together, which matters for VaR and stress tests on mixed credit/equity books.

![Empirical pseudo-observations vs. simulated Gaussian, Student-t and Clayton copulas](copula_comparison.png)

*Empirical pseudo-observations next to samples from each fitted copula. The data cluster in both corners; the Gaussian sample spreads them out, while the Student-t reproduces both corners and the Clayton only the lower one.*

## Method

1. **Data.** S&P 500 (`SPX Index`) and the Bloomberg U.S. Corporate High Yield option-adjusted spread to Treasuries (`LF98TRUU Index` OAS), joined on common trading days.
2. **Transformations.** Equity: daily log returns in percent. Credit: daily spread change in bp, **sign-flipped** (`X_credit = -ΔOAS`) so that a spread widening and an equity loss both sit in the lower tail.
3. **Marginal models** (`rugarch`, chosen by BIC over ARMA, GARCH-type and error-distribution grids):
   - S&P 500: AR(1)-eGARCH(1,1) with skewed-t errors
   - Credit: ARMA(1,1)-GJR-GARCH(1,1) with skewed-t errors
   - Residuals checked with Ljung-Box, squared Ljung-Box and ARCH-LM tests.
4. **Probability integral transform.** Standardized residuals mapped to pseudo-observations with the empirical CDF, `u = rank / (n + 1)`.
5. **Copulas.** Gaussian, Student-t and Clayton fitted by maximum pseudo-likelihood (`copula`); compared on log-likelihood, AIC, BIC, implied Kendall's tau and lower-tail dependence (lambda_L), and checked against empirical tail dependence at the 1%, 2.5%, 5% and 10% quantiles.

## Risk-management application: VaR and ES for a stock/high-yield ETF portfolio

`ETF_VAR_ES.R` applies the same copula-GARCH approach to a tradable portfolio: **$100,000 split 50/50 between SPY (S&P 500 ETF) and HYG (high-yield corporate bond ETF)**, using daily prices from Yahoo Finance (Apr 2007 – Oct 2026).

1. **Marginals:** for each ETF, picks the best ARMA(p,q)-GARCH(1,1) by BIC over p, q in {0, 1}, GJR-GARCH vs. eGARCH, and Student-t vs. skewed-t errors; checks residuals with Ljung-Box.
2. **Copulas:** fits Gaussian, Student-t, Clayton, Gumbel and Frank copulas to the pseudo-observations and reports log-likelihood, AIC, BIC and lower/upper tail dependence.
3. **Simulation:** draws 100,000 joint shocks from each fitted copula (seed 5261), maps them back to returns through the fitted GARCH marginals, and computes the portfolio's **one-day 95% and 99% VaR and Expected Shortfall**, compared with historical simulation.

**Copula fits (SPY/HYG, 4,921 daily returns):**

| Copula | Parameters | Log-lik. | AIC | BIC | lambda_L | lambda_U |
|---|---|---:|---:|---:|---:|---:|
| **Student-t** | rho = 0.689, nu = 7.41 | **1,604.4** | **-3,204.7** | **-3,191.7** | 0.247 | 0.247 |
| Gaussian | rho = 0.683 | 1,539.9 | -3,077.9 | -3,071.4 | 0 | 0 |
| Frank | alpha = 5.56 | 1,476.5 | -2,950.9 | -2,944.4 | 0 | 0 |
| Gumbel | alpha = 1.83 | 1,420.4 | -2,838.9 | -2,832.4 | 0 | 0.538 |
| Clayton | alpha = 1.31 | 1,306.7 | -2,611.4 | -2,604.9 | 0.589 | 0 |

**One-day risk of the 50/50 portfolio** (% of value; in dollars on $100,000 multiply by 1,000):

| Method | VaR 95% | ES 95% | VaR 99% | ES 99% |
|---|---:|---:|---:|---:|
| Historical simulation | 1.208 | 2.146 | 2.619 | 4.026 |
| Student-t copula | 1.201 | 2.071 | 2.505 | 3.790 |
| Gaussian copula | 1.211 | 2.073 | 2.480 | 3.754 |
| Clayton copula | 1.212 | 2.112 | 2.528 | 3.912 |
| Frank copula | 1.194 | 1.996 | 2.412 | 3.578 |
| Gumbel copula | 1.173 | 1.977 | 2.363 | 3.566 |

**What it shows:**
- As with the index data, the **Student-t copula fits best** by a wide margin, with tail dependence of about 0.25 in each tail.
- At 95% the copulas barely differ (VaR 1.17%-1.21%). The choice matters **in the far tail**: 99% ES ranges from 3.57% (Gumbel) to 3.91% (Clayton), about $350 a day on $100,000.
- Copulas with no lower-tail dependence (Gaussian, Frank, Gumbel) give the lowest 99% ES. Gumbel puts its dependence in the *upper* tail (joint gains), so it gives the least protection against joint losses.
- Every copula model's 99% ES is below the historical 4.03%. Clayton, which concentrates dependence in joint crashes, comes closest.

## Repository

| File | Step | Output |
|---|---|---|
| `clean_data.py` | Align SPX and OAS, compute returns and sign-adjusted spread shocks | `aligned_spx_credit_shocks.csv` |
| `spx_time_series.R` | S&P 500 marginal: BIC model search and final fit | `fit_spx`, `spec_spx` |
| `residual_fitting.R` | Credit marginal: BIC search, diagnostics; saves both residual series | `standardized_residuals.csv` |
| `PIT.R` | Pseudo-observations and copula scatterplot | `pseudo_observations.csv`, `copula_scatter.png` |
| `Copula fitting.R` | Fit and compare the three copulas; empirical tail dependence; scatterplot comparison | comparison table, `copula_comparison.png` |
| `ETF_VAR_ES.R` | Standalone: SPY/HYG copula-GARCH, simulated VaR and ES | `ETF price.csv`, `ETF copula results.csv`, `ETF VAR ES result.csv` |

**Data and results included:**

| File | Contents |
|---|---|
| `standardized_residuals.csv` | Standardized GARCH residuals for both series (`z_spx`, `z_credit`), 5,206 days |
| `pseudo_observations.csv` | The residuals plus their pseudo-observations (`u_spx`, `u_credit`); the input to `Copula fitting.R` |
| `copula_comparison.png` | Empirical vs. simulated copula scatterplots |
| `ETF price.csv` | SPY and HYG adjusted closes from Yahoo Finance, Apr 2007 – Oct 2026 |
| `ETF copula results.csv` | Copula comparison table for SPY/HYG |
| `ETF VAR ES result.csv` | One-day VaR and ES by method, % of portfolio value |

With `pseudo_observations.csv` you can rerun the copula step without Bloomberg access.

## Reproducing

**Data.** The raw Bloomberg series (`SPX.csv`, `OAS.csv`) and `aligned_spx_credit_shocks.csv`, which contains them, are licensed and not included. To start from the beginning, export two CSVs from a Bloomberg Terminal, each with a `Date` column and one value column:
- `spx.csv`: `SPX Index` daily close
- `oas.csv`: `LF98TRUU Index` OAS to Treasuries, in bp

**Requirements.** Python 3 with `pandas` and `numpy`; R with `rugarch` and `copula`.

**Run in order:**
```bash
python clean_data.py
```
Then in one R session (`residual_fitting.R` reuses `spec_spx` from the S&P script):
```r
source("spx_time_series.R")
source("residual_fitting.R")
source("PIT.R")
source("Copula fitting.R")
```

> The scripts currently read and write files in a local folder (`C:/Users/.../stats/`). Change those paths to your own data folder before running.

The ETF risk script needs no Bloomberg data; it downloads prices itself (requires `quantmod`, `rugarch` and `copula`, and an internet connection):
```r
source("ETF_VAR_ES.R")
```
It writes its output CSVs to the current working directory. Its first line installs `quantmod` and `rugarch`; skip that line if you already have them.

`clean_data.py` prints sanity checks: the OAS should start around 300-400 bp, peak near 2,000 bp in late 2008, and the script should report 5,206 trading days.

## Limitations

- Copula parameters are constant over the sample; a time-varying or regime-switching copula could show whether dependence strengthens in crises.
- Two-step (inference-functions-for-margins style) estimation ignores uncertainty from the marginal models in the copula standard errors.
- Daily OAS can be stale on illiquid days, which shows up as autocorrelation in spread changes (hence the wider ARMA grid for credit).
