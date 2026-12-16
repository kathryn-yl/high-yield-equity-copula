install.packages(c("quantmod", "rugarch"))
library(quantmod)
library(rugarch)
library(copula)
w  <- 0.5        
S0 <- 100000     

#Price from Yahoo Finance
getSymbols(c("SPY", "HYG"), src = "yahoo", from = "2007-04-01", to = "2026-10-31")
px <- merge(Ad(SPY), Ad(HYG), join = "inner")
colnames(px) <- c("SPY", "HYG")
write.csv(data.frame(Date = index(px), coredata(px)), "ETF price.csv", row.names = FALSE)

#Daily log retunr
ret <- na.omit(100 * diff(log(px)))      
n   <- nrow(ret)
cat("Sample:", format(start(ret)),  "to", format(end(ret)), " T =", n, "\n")

#Arma garch
select_garch <- function(x, name) {
  grid <- expand.grid(p = 0:1, q = 0:1, vm = c("gjrGARCH", "eGARCH"),
                      d = c("std", "sstd"), stringsAsFactors = FALSE)
  fits <- vector("list", nrow(grid))
  grid$BIC <- NA
  for (i in seq_len(nrow(grid))) {
    s <- ugarchspec(mean.model = list(armaOrder = c(grid$p[i], grid$q[i])),
                    variance.model = list(model = grid$vm[i], garchOrder = c(1, 1)),
                    distribution.model = grid$d[i])
    f <- tryCatch(ugarchfit(s, x, solver = "hybrid"), error = function(e) NULL)
    if (!is.null(f) && f@fit$convergence == 0) {
      grid$BIC[i] <- infocriteria(f)[2]
      fits[[i]] <- f
    }
  }
  cat("\nTop 5 models for", name, "(BIC per observation):\n")
  print(head(grid[order(grid$BIC), ], 5), row.names = FALSE)
  fits[[which.min(grid$BIC)]]
}

fit_E <- select_garch(as.numeric(ret$SPY), "SPY")
fit_H <- select_garch(as.numeric(ret$HYG), "HYG")
fit_E
fit_H

z_E <- as.numeric(residuals(fit_E, standardize = TRUE))
z_H <- as.numeric(residuals(fit_H, standardize = TRUE))
cat("\nLjung-Box p-values (lag 10): SPY", round(Box.test(z_E, 10, "Ljung-Box")$p.value, 3),
    " HYG", round(Box.test(z_H, 10, "Ljung-Box")$p.value, 3), "\n")

#Pseudo observations
U <- cbind(rank(z_E) / (n + 1), rank(z_H) / (n + 1))
cat("Kendall's tau:", round(cor(U[, 1], U[, 2], method = "kendall"), 3), "\n")

#Fit copulas
fits <- list(
  Gaussian    = fitCopula(normalCopula(dim = 2), U, method = "mpl"),
  `Student-t` = fitCopula(tCopula(dim = 2, df.fixed = FALSE), U, method = "mpl"),
  Clayton     = fitCopula(claytonCopula(dim = 2), U, method = "mpl", optim.method = "Brent", lower = 0.01, upper = 20),
  Gumbel      = fitCopula(gumbelCopula(dim = 2), U, method = "mpl",optim.method = "Brent", lower = 1.01, upper = 20),
  Frank       = fitCopula(frankCopula(dim = 2), U, method = "mpl",optim.method = "Brent", lower = 0.01, upper = 50))

cop_tab <- do.call(rbind, lapply(names(fits), function(m) {
  f <- fits[[m]]; ll <- as.numeric(logLik(f)); k <- length(coef(f))
  data.frame(Model = m,
             Params  = paste(names(coef(f)), round(coef(f), 4), collapse = ", "),
             LogLik  = round(ll, 2),
             AIC     = round(-2 * ll + 2 * k, 2),
             BIC     = round(-2 * ll + k * log(n), 2),
             lambdaL = round(unname(lambda(f@copula)["lower"]), 4),
             lambdaU = round(unname(lambda(f@copula)["upper"]), 4))
}))
cat("\nCopula fits for SPY and HYG:\n")
print(cop_tab, row.names = FALSE)

#Var ES
par_of <- function(f, nm, default) { cf <- coef(f); if (nm %in% names(cf)) cf[[nm]] else default }
dist_E <- fit_E@model$modeldesc$distribution
dist_H <- fit_H@model$modeldesc$distribution
mu_E <- as.numeric(fitted(fit_E)); sig_E <- as.numeric(sigma(fit_E))
mu_H <- as.numeric(fitted(fit_H)); sig_H <- as.numeric(sigma(fit_H))

port <- function(rE, rH) w * (exp(rE / 100) - 1) + (1 - w) * (exp(rH / 100) - 1)

risk <- function(rp) {
  L <- -rp
  v95 <- quantile(L, 0.95); v99 <- quantile(L, 0.99)
  c(VaR95 = v95, ES95 = mean(L[L >= v95]), VaR99 = v99, ES99 = mean(L[L >= v99]))
}

nsim <- 100000
set.seed(5261)
sim_port <- function(cop) {
  u  <- rCopula(nsim, cop)
  zE <- qdist(dist_E, u[, 1], skew = par_of(fit_E, "skew", 1), shape = par_of(fit_E, "shape", 5))
  zH <- qdist(dist_H, u[, 2], skew = par_of(fit_H, "skew", 1), shape = par_of(fit_H, "shape", 5))
  t  <- sample.int(n, nsim, replace = TRUE)
  port(mu_E[t] + sig_E[t] * zE, mu_H[t] + sig_H[t] * zH)
}

risk_tab <- rbind(Historical = risk(port(as.numeric(ret$SPY), as.numeric(ret$HYG))),
                  t(sapply(fits, function(f) risk(sim_port(f@copula)))))
colnames(risk_tab) <- c("VaR95", "ES95", "VaR99", "ES99")

cat("\nOne-day VaR and ES, % of portfolio value:\n")
print(round(100 * risk_tab, 3))
cat("\nOne-day VaR and ES in USD on a $100,000 portfolio:\n")
print(round(S0 * risk_tab, 0))

write.csv(cop_tab, "ETF copula results.csv", row.names = FALSE)
write.csv(round(100 * risk_tab, 3), "ETF VAR ES result.csv")
