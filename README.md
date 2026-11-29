# Modeling Tail Dependence Between US High-Yield Credit Spreads and Equities

This repository contains empirical econometric code evaluating non-linear dependence structures and joint extreme downside movements between US high-yield credit spreads and equity returns.

### Methodology
- **Marginal Models:** Filtered returns and spread changes via ARMA-GARCH / GJR-GARCH to account for volatility clustering, leverage effects, and fat tails.
- **Joint Dependence Structure:** Fitted parametric copulas (Gaussian, Student's t, Clayton) to evaluate tail dependence coefficients and asymmetric co-movements during market stress.
