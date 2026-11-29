library(rugarch)

df <- read.csv("C:/Users/jdkwe/Downloads/stats/aligned_spx_credit_shocks.csv")

# ---- 1. Compare candidate models for the credit series by BIC ----
# Wider ARMA grid than for SPX: spread changes often show stronger
# autocorrelation because of stale dealer pricing.
arma_grid <- list(c(0,0), c(1,0), c(0,1), c(1,1), c(2,0), c(2,1), c(1,2))
results <- data.frame()
df$X_credit_s <- df$X_credit / 10      # rescale to help the optimizer converge

for (arma in arma_grid) {
  for (vm in c("gjrGARCH", "eGARCH")) {
    for (d in c("std", "sstd")) {
      label <- sprintf("ARMA(%d,%d) %-8s %-4s", arma[1], arma[2], vm, d)
      s <- ugarchspec(mean.model = list(armaOrder = arma),
                      variance.model = list(model = vm, garchOrder = c(1, 1)),
                      distribution.model = d)
      f <- tryCatch(ugarchfit(s, data = df$X_credit_s, solver = "solnp"),
                    error = function(e) NULL, warning = function(w) NULL)
      bic <- if (is.null(f) || f@fit$convergence != 0) NA else infocriteria(f)[2]
      cat(label, "BIC:", round(bic, 4), "\n")      # progress, printed as each model finishes
      results <- rbind(results, data.frame(model = label, BIC = bic))
    }
  }
}
results[order(results$BIC), ]

results <- results[order(results$BIC), ]
print(results, row.names = FALSE)   # lowest BIC at the top; NA = did not converge

# ---- 2. Fit the best model and print full diagnostics ----
best <- results[1, ]
spec_credit <- ugarchspec(mean.model = list(armaOrder = c(1, 1)),
                          variance.model = list(model = "gjrGARCH", garchOrder = c(1, 1)),
                          distribution.model = "sstd")
fit_credit <- ugarchfit(spec_credit, data = df$X_credit_s, solver = "hybrid")
fit_credit
 # check Ljung-Box, squared Ljung-Box and ARCH-LM tests


for (arma in list(c(2,1), c(2,2), c(3,0), c(3,1), c(4,0), c(5,0))) {
  s <- ugarchspec(mean.model = list(armaOrder = arma),
                  variance.model = list(model = "gjrGARCH", garchOrder = c(1, 1)),
                  distribution.model = "sstd")
  f <- tryCatch(ugarchfit(s, data = df$X_credit_s, solver = "hybrid"), error = function(e) NULL)
  if (is.null(f)) { cat(sprintf("ARMA(%d,%d) failed\n", arma[1], arma[2])); next }
  z <- as.numeric(residuals(f, standardize = TRUE))
  k <- sum(arma)
  p5  <- Box.test(z, lag = 5,  type = "Ljung-Box", fitdf = k)$p.value
  p10 <- Box.test(z, lag = 10, type = "Ljung-Box", fitdf = k)$p.value
  cat(sprintf("ARMA(%d,%d)  BIC: %.4f  LB(5) p: %.3f  LB(10) p: %.3f\n",
              arma[1], arma[2], infocriteria(f)[2], p5, p10))
}

z_credit <- as.numeric(residuals(fit_credit, standardize = TRUE))
round(acf(z_credit, lag.max = 10, plot = FALSE)$acf[2:11], 3)

round(acf(df$X_credit, lag.max = 1, plot = FALSE)$acf[2], 3)

df <- read.csv("C:/Users/jdkwe/Downloads/stats/aligned_spx_credit_shocks.csv")   # make sure df is the new file
nrow(df)   # should print 5206

fit_spx <- ugarchfit(spec_spx, data = df$r_spx, solver = "hybrid")
fit_spx    # check diagnostics again

z_spx    <- as.numeric(residuals(fit_spx, standardize = TRUE))
z_credit <- as.numeric(residuals(fit_credit, standardize = TRUE))
z_out <- data.frame(Date = df$Date, z_spx = z_spx, z_credit = z_credit)
write.csv(z_out, "C:/Users/jdkwe/Downloads/stats/standardized_residuals.csv", row.names = FALSE)
