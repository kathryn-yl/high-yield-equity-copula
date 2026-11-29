z <- read.csv("C:/Users/jdkwe/Downloads/stats/standardized_residuals.csv")
n <- nrow(z)

# u = rank / (n + 1): the empirical CDF in your equation
z$u_spx    <- rank(z$z_spx)    / (n + 1)
z$u_credit <- rank(z$z_credit) / (n + 1)

# Checks
range(z$u_spx); range(z$u_credit)                       # strictly inside (0, 1)
cor(z$u_spx, z$u_credit, method = "kendall")            # overall dependence

# Copula scatterplot, saved to file
png("C:/Users/jdkwe/Downloads/stats/copula_scatter.png", width = 1600, height = 1600, res = 250)
plot(z$u_spx, z$u_credit, pch = 16, cex = 0.3,
     xlab = "u (S&P 500)", ylab = "u (credit)")
dev.off()

write.csv(z, "C:/Users/jdkwe/Downloads/stats/pseudo_observations.csv", row.names = FALSE)
