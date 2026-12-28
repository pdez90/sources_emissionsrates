# Non-negative factor analysis (PMF-like NMF) of the open-path fenceline gases, to split each path's methane into a
# refinery-gas part (methane that comes with butane, propane, ethylene, aromatics) and a methane-only part (Hite and
# other non-refinery sources). Output: per path-step methane attributed to each factor, for 03_suncor_methane.R.
# Enhancements: value - weekly path offset (windy-daytime median deviation from the network median, as in 03)
# - the step's 2nd-lowest path (common background), floored at 0. Each species scaled by its 99th percentile.
suppressMessages(library(data.table))
BASE <- Sys.getenv("SUNCOR_BASE", file.path(Sys.getenv("EMIS_REPO", getwd()), "suncor")); OUT <- file.path(BASE, "results"); set.seed(11)
W <- readRDS(file.path(BASE, "processed", "fenceline_5min.rds"))
W[, `:=`(hr = as.POSIXlt(t_mst, tz = "UTC")$hour, wk = format(as.Date(t_mst), "%G-%V"), ws = ws_mph*0.44704)]
SPC <- c("ch4", "but", "eth", "benz", "tol", "nh3")       # CO (49% coverage) and propane (12%) left out; H2S almost always below detection
for (s in SPC) { W[, dev := get(s) - median(get(s), na.rm = TRUE), by = t_unix]
  O <- W[ws > 4 & hr >= 9 & hr < 17 & is.finite(dev), .(o = median(dev), n = .N), by = .(path, wk)]
  W[O, on = .(path, wk), o := fifelse(i.n >= 24, i.o, 0)]; W[is.na(o), o := 0]
  W[, y := get(s) - o][, bg := { v <- sort(y[is.finite(y)]); if (length(v) >= 5) v[2] else NA_real_ }, by = t_unix]
  W[, (paste0("e_", s)) := pmax(y - bg, 0)]; W[, c("dev", "o", "y", "bg") := NULL] }
E <- W[complete.cases(W[, paste0("e_", SPC), with = FALSE])]
X <- as.matrix(E[, paste0("e_", SPC), with = FALSE]); sc <- apply(X, 2, quantile, .99); sc[sc <= 0] <- 1; Xs <- sweep(X, 2, sc, "/")
cat("path-steps used:", nrow(Xs), " scale (ppb, p99):", paste(SPC, round(sc), collapse = "  "), "\n")
nmf <- function(V, k, it = 400, Wi = NULL) { n <- nrow(V); m <- ncol(V); eps <- 1e-9
  H <- matrix(runif(k*m), k, m); G <- if (is.null(Wi)) matrix(runif(n*k), n, k) else Wi
  for (i in seq_len(it)) { H <- H * (t(G) %*% V)/(t(G) %*% G %*% H + eps); G <- G * (V %*% t(H))/(G %*% (H %*% t(H)) + eps) }
  list(G = G, H = H) }
fitG <- function(V, H, it = 200) { G <- matrix(1, nrow(V), nrow(H)); HH <- H %*% t(H); VH <- V %*% t(H); for (i in seq_len(it)) G <- G * VH/(G %*% HH + 1e-9); G }
idx <- sample(nrow(Xs), min(3e5, nrow(Xs)))
RES <- list()
for (k in 2:4) { set.seed(100 + k); best <- NULL
  for (r in 1:3) { f <- nmf(Xs[idx, ], k); err <- sum((Xs[idx, ] - f$G %*% f$H)^2); if (is.null(best) || err < best$err) best <- c(f, err = err) }
  H <- best$H; H <- H/rowSums(H)                                     # normalise profiles (scaled units)
  prof <- sweep(H, 2, sc, "*")                                       # back to ppb per unit contribution
  G <- fitG(Xs, H); fit <- G %*% H
  r2 <- 1 - colSums((Xs - fit)^2)/colSums(sweep(Xs, 2, colMeans(Xs))^2)
  cat(sprintf("\nk = %d  explained variance by species: %s\n", k, paste(SPC, round(r2, 2), collapse = "  ")))
  P <- data.table(k = k, factor = seq_len(k), prof); setnames(P, c("k", "factor", SPC)); print(P[, lapply(.SD, signif, 3)])
  # share of each species' total enhancement carried by each factor
  sh <- sapply(seq_len(k), function(j) colSums(outer(G[, j], H[j, ]))/colSums(fit)); dimnames(sh) <- list(SPC, paste0("F", seq_len(k)))
  print(round(sh, 2)); RES[[k]] <- list(H = H, G = G, prof = P, share = sh) }
fwrite(rbindlist(lapply(2:4, function(k) RES[[k]]$prof)), file.path(OUT, "fence_factor_profiles.csv"))
# methane attributed to the refinery-gas factor(s) = factors whose butane share of the scaled profile is largest
K <- as.integer(Sys.getenv("FENCE_K", "3")); H <- RES[[K]]$H; G <- RES[[K]]$G
sh <- RES[[K]]$share; ref <- which(sh["ch4", ] >= 0 & (sh["but", ] > 0.5 | sh["eth", ] > 0.5))   # factors carrying most butane or ethylene
if (nzchar(Sys.getenv("FENCE_REF"))) ref <- as.integer(strsplit(Sys.getenv("FENCE_REF"), ",")[[1]])
G[!is.finite(G)] <- 0
cat("\nchosen k =", K, " refinery-gas factor(s):", ref, "\n")
ch4_ref <- (G[, ref, drop = FALSE] %*% H[ref, "e_ch4", drop = FALSE])[, 1]*sc["e_ch4"]
ch4_oth <- (G[, -ref, drop = FALSE] %*% H[-ref, "e_ch4", drop = FALSE])[, 1]*sc["e_ch4"]
A <- data.table(t_unix = E$t_unix, path = E$path, ch4_refinery = ch4_ref, ch4_other = ch4_oth, but_fit = (G %*% H[, "e_but"])[, 1]*sc["e_but"])
saveRDS(A, file.path(BASE, "processed", sprintf("fence_factor_ch4_k%d_ref%s.rds", K, paste(ref, collapse = ""))))
cat(sprintf("mean CH4 enhancement: refinery factor %.1f ppb, other %.1f ppb (rows %d)\n", mean(ch4_ref), mean(ch4_oth), nrow(A)))
