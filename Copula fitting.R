library(copula)
z <- read.csv("pseudo_observations.csv")
U <- as.matrix(z[, c("u_spx", "u_credit")])
#5206
n <- nrow(U)                                   
#1.Fit 3 copulas by pseudo max likelihood 
fit_gauss <- fitCopula(normalCopula(dim = 2),U,method = "mpl")
fit_t <- fitCopula(tCopula(dim = 2, df.fixed= FALSE), U, method = "mpl")

# Clayton
# Kendall tau inversion
fit_clay<- fitCopula(claytonCopula(dim = 2),U,method = "mpl",optim.method = "Brent", lower= 0.01, upper= 20)

fits<- list(Gaussian = fit_gauss, `Student-t` = fit_t, Clayton = fit_clay)

#2.Log likelihood, AIC, BIC, lower-tail dependence
tab <- do.call(rbind, lapply(names(fits), function(m) {
  f  <- fits[[m]]
  ll <- logLik(f)
  k  <- length(coef(f))
  data.frame(Model   = m,
             Params  = paste(names(coef(f)), round(coef(f), 4), collapse = ", "),
             LogLik  = round(as.numeric(ll), 2),
             AIC     = round(-2 * as.numeric(ll) + 2 * k, 2),
             BIC     = round(-2 * as.numeric(ll) + k * log(n), 2),
             lambdaL = round(unname(lambda(f@copula)["lower"]), 4),
             tau     = round(tau(f@copula), 4))
}))
print(tab, row.names = FALSE)
#tau = 0.335
cor(U[, 1], U[, 2],method = "kendall")       

#3.Empirical tail dependence for comparison
qs <- c(0.01, 0.025, 0.05, 0.10)
emp <- data.frame(q = qs,
                  lambdaL_emp = sapply(qs, function(q) mean(U[,1] <= q & U[,2] <= q) / q),
                  lambdaU_emp = sapply(qs, function(q) mean(U[,1] >  1-q & U[,2] > 1-q) / q))
print(round(emp, 3))

#4.Scatterplot
set.seed(5261)
sims <- list(Empirical = U,
             Gaussian = rCopula(n, fit_gauss@copula),
             `Student-t` = rCopula(n, fit_t@copula),
             Clayton = rCopula(n, fit_clay@copula))

png("copula_comparison.png", width = 2400, height = 2400, res = 250)
par(mfrow = c(2, 2), mar = c(4, 4, 2, 1))
for (m in names(sims)) {
  plot(sims[[m]], pch = 16, cex = 0.25, xlim = c(0, 1), ylim = c(0, 1),
       xlab = "u (S&P 500)", ylab = "u (credit)", main = m)
}
dev.off()

