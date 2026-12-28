# P06s: headline table, old N24 vs the six sigma x ppb combinations; SRU3-omitted C005 bias
library(data.table); P <- rbindlist(lapply(list.files("results/P/P06","^P06_.*csv$",full.names=TRUE),fread),fill=TRUE)
old <- fread("results/N/N24/N24_setups.csv")[case%in%c("S1","W"),.(case,el,bias_old=bias,rel_bias_old=rel_bias)]
H <- dcast(P[el%in%c("TOTAL","FLARES","STACKS","F1","GBR","C005","H-25","SRU3")],case+el~sigma+ug_per_ppb,value.var="rel_bias")
H <- merge(H,old[,.(case,el,rel_bias_old)],by=c("case","el"),all.x=TRUE); fwrite(H,"results/P/P06/P06_headline_rel_bias.csv")
B <- dcast(P[el%in%c("TOTAL","C005")],case+el~sigma+ug_per_ppb,value.var="bias"); B <- merge(B,old[,.(case,el,bias_old)],by=c("case","el"),all.x=TRUE); fwrite(B,"results/P/P06/P06_headline_bias_tyr.csv")
print(H[el=="TOTAL",lapply(.SD,\(z) if(is.numeric(z)) round(100*z,2) else z)]); print(B[,lapply(.SD,\(z) if(is.numeric(z)) round(z,1) else z)])
