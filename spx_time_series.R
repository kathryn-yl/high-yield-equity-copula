library(rugarch)
df <- read.csv("C:/Users/jdkwe/Downloads/stats/aligned_spx_credit_shocks.csv")

spec <- ugarchspec(
  mean.model = list(armaOrder = c(1, 1)),
  variance.model = list(model = "gjrGARCH", garchOrder = c(1, 1)),
  distribution.model = "std")

fit_spx <- ugarchfit(spec, data = df$r_spx)
fit_spx                              # prints estimates + Ljung-Box and ARCH-LM tests
z_spx <- residuals(fit_spx, standardize = TRUE)

for (arma in list(c(0,0), c(1,0), c(1,1))) {
  for (vm in c("gjrGARCH", "eGARCH")) {
    for (d in c("std", "sstd")) {
      s <- ugarchspec(mean.model = list(armaOrder = arma),
                      variance.model = list(model = vm, garchOrder = c(1,1)),
                      distribution.model = d)
      f <- ugarchfit(s, data = df$r_spx, solver = "hybrid")
      cat(sprintf("ARMA(%d,%d) %-8s %-4s BIC: %.4f\n", arma[1], arma[2], vm, d, infocriteria(f)[2]))
    }}}

spec_spx <- ugarchspec(mean.model = list(armaOrder = c(1, 0)),
                       variance.model = list(model = "eGARCH", garchOrder = c(1, 1)),
                       distribution.model = "sstd")
fit_spx <- ugarchfit(spec_spx, data = df$r_spx, solver = "hybrid")
fit_spx

z_spx <- as.numeric(residuals(fit_spx, standardize = TRUE))

