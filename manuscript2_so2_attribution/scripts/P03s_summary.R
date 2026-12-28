# P03s: old vs v1-rerun vs v2 side by side, one CSV per analysis (non-negativity, coverage, perfect transport)
library(data.table); P <- "results/P/P03"; rd <- function(f,lab) if(file.exists(f)) fread(f)[,src:=lab] else NULL
B <- rbindlist(list(rd("results/N/N22/N22b_nonneg.csv","old (N22b)"),rd(file.path(P,"P03b_nonneg_v1.csv"),"v1 rerun"),rd(file.path(P,"P03b_nonneg_v2.csv"),"v2")),fill=TRUE)
fwrite(dcast(B,case+kind+el~src,value.var=c("bias","cov95","false_det","false_det_onesided","false_det_pgt1")),file.path(P,"P03b_nonneg_old_vs_new.csv"))
n <- rd("results/N/N22/N22d_interval_coverage_nei.csv","old (N22d)"); n[,method:=sub(" (reference)"," (transport variance)",method,fixed=TRUE)]
o4 <- rd("results/N/N04b_coverage.csv","old (N04b, old positions)"); o4[,method:="(b) ensemble: low-rank transport covariance (20 members)"]
D <- rbindlist(list(n,o4,rd(file.path(P,"P03d_coverage_v1.csv"),"v1 rerun"),rd(file.path(P,"P03d_coverage_v2.csv"),"v2")),fill=TRUE)
fwrite(dcast(D,method+el~src,value.var=c("cov95","width95","rel_bias")),file.path(P,"P03d_coverage_old_vs_new.csv"))
T <- rbindlist(list(rd(file.path(P,"P03pt_perfect_transport_v1.csv"),"v1"),rd(file.path(P,"P03pt_perfect_transport_v2.csv"),"v2")),fill=TRUE)
fwrite(dcast(T,case+interval+el~src,value.var=c("rel_bias","cov95","width95")),file.path(P,"P03pt_perfect_transport_old_vs_new.csv"))
print(dcast(D[el%in%c("TOTAL","SRU3","C005","GBR")],method+el~src,value.var="cov95"))
