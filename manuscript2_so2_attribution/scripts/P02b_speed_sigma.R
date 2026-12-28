# Single-MAD speed-dependent wind-direction sigma used by the speed-dependent cases (P02 rules): the N01 sigma (results/N/N01_speed_sigma.csv,
# 1.4826 x MAD of CCND-minus-Welby direction differences by speed bin) divided by 1.4826. Writes results/P/P02/P02_speed_sigma_single_mad.csv.
library(data.table); s <- fread("results/N/N01_speed_sigma.csv"); s[,sigma:=sigma/1.4826]; s[,source:=paste(source,"single MAD")]
fwrite(s,"results/P/P02/P02_speed_sigma_single_mad.csv"); print(s)
