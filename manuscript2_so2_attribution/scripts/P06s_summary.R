# P06s: headline table for the measurement-error rule x ppb-factor combinations; SRU3-omitted C005 bias
library(data.table); P <- rbindlist(lapply(list.files("results/P/P06","^P06_(trim|mad1|double)_.*csv$",full.names=TRUE),fread),fill=TRUE)
H <- dcast(P[el%in%c("TOTAL","FLARES","STACKS","F1","GBR","C005","H-25","SRU3")],case+el~sigma+ug_per_ppb,value.var="rel_bias")
fwrite(H,"results/P/P06/P06_headline_rel_bias.csv")
B <- dcast(P[el%in%c("TOTAL","C005")],case+el~sigma+ug_per_ppb,value.var="bias"); fwrite(B,"results/P/P06/P06_headline_bias_tyr.csv")
print(H[el=="TOTAL",lapply(.SD,\(z) if(is.numeric(z)) round(100*z,2) else z)]); print(B[,lapply(.SD,\(z) if(is.numeric(z)) round(z,1) else z)])
