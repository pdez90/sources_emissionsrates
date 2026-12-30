# Monitoring additions, one at a time and combined; paired random streams, seed 16000. Arg: trim | mad.
R_ <- commandArgs(TRUE); options(so2.error_rule=if(length(R_)) R_[1] else "trim",so2.paired=TRUE); source("scripts/setup.R"); source("scripts/investment_configs.R")
C_ <- \(U,ex,t) list(U=U,ex=ex,t=t)
cfgs <- list(`existing network`=C_(REF,NULL,"none"),`met tower`=C_(Umet,NULL,"none"),`plume-height wind`=C_(Uvert,NULL,"none"),`one monitor between source groups`=C_(REF,BETW,"none"),`six perimeter monitors`=C_(REF,PERI,"none"),
  `met tower + between monitor`=C_(Umet,BETW,"none"),`met tower + perimeter`=C_(Umet,PERI,"none"),`satellite timing`=C_(REF,NULL,"assim"),`perfect hourly timing`=C_(REF,NULL,"hourly"),`met tower + satellite timing`=C_(Umet,NULL,"assim"),`met tower + perfect hourly timing`=C_(Umet,NULL,"hourly"),
  `met tower + satellite timing + seven monitors`=C_(Umet,SEVEN,"assim"),`met tower + perfect hourly timing + seven monitors`=C_(Umet,SEVEN,"hourly"),`everything with plume-height wind`=C_(Uall,SEVEN,"assim"),`everything with plume-height wind, perfect hourly timing`=C_(Uall,SEVEN,"hourly"))
out <- list(); ER <- list(); VI <- list(); psd_ <- \(x) sqrt(mean((x-mean(x))^2))
for(n in names(cfgs)){ c <- cfgs[[n]]; r <- run_config(n,c$U,invest_I(c$U,c$ex,c$t),200,16000); jc <- \(d) d[,.(k=all(truth>=lo95&truth<=hi95)),by=rep][,mean(k)]; g <- metrics(rbind(r$gauss,r$total)); m <- metrics(rbind(r$boot,r$boot_total))
  out[[n]] <- m[,`:=`(config=n,joint_cov95_all5=jc(r$boot),gauss_cov95=g$cov95[match(m$el,g$el)],gauss_joint_cov95_all5=jc(r$gauss))]; t <- dcast(r$total,rep~el,value.var=c("est","truth"))
  e <- ER[[n]] <- t[,.(config=n,rep,eT=est_TOTAL-truth_TOTAL,eF=est_FLARES-truth_FLARES,eS=est_STACKS-truth_STACKS)]
  VI[[n]] <- e[,.(config=n,n_rep=.N,T_bias=mean(eT),T_sd=psd_(eT),T_rmse=sqrt(mean(eT^2)),F_bias=mean(eF),F_sd=psd_(eF),S_bias=mean(eS),S_sd=psd_(eS),varF=psd_(eF)^2,varS=psd_(eS)^2,twocov=2*mean((eF-mean(eF))*(eS-mean(eS))),varT=psd_(eT)^2,corFS=cor(eF,eS))]; cat(n,"done\n") }
ER <- rbindlist(ER); a <- ER[config=="existing network"][order(rep)]$eT; set.seed(1919); IX <- replicate(2000,sample.int(length(a),replace=TRUE)); q <- \(x) sqrt(mean(x^2))
PD <- rbindlist(lapply(names(cfgs)[-1],\(n){ b <- ER[config==n][order(rep)]$eT; bs <- apply(IX,2,\(i) q(a[i])-q(b[i])); data.table(config=n,rmse_existing=q(a),rmse_config=q(b),existing_minus_config=q(a)-q(b),se=sd(bs),lo95=quantile(bs,.025),hi95=quantile(bs,.975),cor_errors=cor(a,b)) }))[,clear:=abs(existing_minus_config)>2*se]
sv <- \(x,f) put(x[,error_rule:=RULE],"investments",sprintf("%s_%s.csv",f,RULE)); sv(rbindlist(out,fill=TRUE),"investments"); sv(ER,"rep_errors"); sv(rbindlist(VI),"variance_terms"); sv(PD,"paired_total_rmse"); print(PD)
