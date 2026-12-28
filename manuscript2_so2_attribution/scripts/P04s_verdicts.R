# P04s: N18 transfer verdicts (N18 rules item 5) for old, mixed (corrected), all-NEI (corrected)
library(data.table); P <- fread("results/P/P04/P04_N18_performance_v2.csv"); O <- fread("results/N/N18/N18_performance.csv")[,set:="old (v1)"]
V <- rbindlist(list(O,P),fill=TRUE)[,.(pooled_AUC=AUC[family=="POOLED"],min_family_AUC=min(AUC[family!="POOLED"],na.rm=TRUE),worst_family=family[family!="POOLED"][which.min(AUC[family!="POOLED"])]),by=.(set,diagnostic)]
V[,transfers:=pooled_AUC>=0.75&min_family_AUC>=0.70]; fwrite(V,"results/P/P04/P04_N18_transfer_verdicts.csv")
print(dcast(V,diagnostic~set,value.var=c("pooled_AUC","transfers"))[,lapply(.SD,\(z) if(is.numeric(z)) round(z,3) else z)])
print(V[grepl("logistic",diagnostic),.(set,diagnostic,min_family_AUC=round(min_family_AUC,3),worst_family)])
