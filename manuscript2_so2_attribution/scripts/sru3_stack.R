# Do the conclusions depend on the SRU3 stack data? The 2021 modelling report gives 0.25 m, 2.94 m/s and 1042.04 K; the source table has 0.8 m, 8 m/s
# and 1000 K, drawn per replicate. The draws are always made first and then overwritten, so all other random numbers are the same in every cell.
source("scripts/setup.R"); NR <- 200; SEED <- 24000; I5 <- 5L; rp <- fread("data/source_table_sensitivity.csv")[src=="SRU3"]; REP <- list(d=rp$d,vs=rp$vs,Ts=rp$Ts)
MODE <- "drawn"; draw_release_ <- draw_release
draw_release <- function(i,U){ s <- draw_release_(i,U); if(i!=I5) return(s); n <- as.list(SRC[i]); switch(MODE,drawn=s,table=n,report=modifyList(n,REP),`report, position drawn`=modifyList(s,REP),stop("MODE")) }
with_mode <- function(m,expr){ MODE <<- m; on.exit(MODE <<- "drawn"); force(expr) }; G20 <- readRDS(GBAR20); rel <- function(x,y) max(abs(x-y))/max(abs(y))
INV <- list(table=list(G=G0,GB=G20,V0=tvar(upd(REF,wd_sd=0)),V20=tvar(REF)))
INV$report <- with_mode("report",{ G <- G0; G[,,I5] <- fp(modifyList(spec(I5),REP),MET0,REC); list(G=G,GB=gbar(REF),V0=tvar(upd(REF,wd_sd=0)),V20=tvar(REF)) }); stopifnot(rel(INV$report$GB[,,-I5],G20[,,-I5])<1e-9)
B0 <- upd(INV0,tau=TAU,Lkm=LKM,skill=FALSE); MK <- list(sharp=\(k) upd(B0,trvar=k$V0,G=k$G),wind_averaged=\(k) upd(B0,trvar=k$V20,G=k$GB))
CS <- data.table(cell=c("main","report truth","report truth and inversion","table truth, no draw","report truth, position drawn"),mode=c("drawn","report","report","table","report, position drawn"),inv=c("table","table","report","table","table")); D <- list()
for(s in names(MK)) for(i in seq_len(nrow(CS))){ r <- with_mode(CS$mode[i],run_config(s,REF,MK[[s]](INV[[CS$inv[i]]]),NR,SEED)); k <- c("rep","el","truth","est","lo95","hi95"); D[[paste(s,i)]] <- rbind(r$gauss[,..k],r$total[,..k])[,`:=`(setup=s,cell=CS$cell[i])]; cat(s,CS$cell[i],"done\n") }
D <- rbindlist(D)[,err:=est-truth]; by_ <- c("setup","cell","el"); stopifnot(D[,.(n=uniqueN(signif(truth,10))),by=.(rep,el)][,all(n==1)])
O <- D[,.(truth=mean(truth),mean_est=mean(est),bias=mean(err),bias_se=sd(err)/sqrt(.N),rel_bias=mean(err)/mean(truth),rmse=sqrt(mean(err^2)),cov95=mean(truth>=lo95&truth<=hi95),n_rep=.N),by=by_]
K <- merge(O[cell=="main"],fread("results/headline/setups_trim.csv")[,.(setup=case,el,b0=bias,r0=rmse)],by=c("setup","el")); stopifnot(nrow(K)==16,K[,max(abs(bias-b0),abs(rmse-r0))]<1e-9)
set.seed(2020); IX <- replicate(2000,sample.int(NR,replace=TRUE)); rm_ <- \(e) sqrt(mean(e^2)); se <- \(v) sd(v)/sqrt(length(v))
pd <- function(ref,sfx){ X <- merge(D[cell!=ref],D[cell==ref,.(setup,el,rep,e0=err)],by=c("setup","el","rep")); setorder(X,setup,cell,el,rep)
  R <- X[,.(d_bias=mean(err-e0),d_bias_se=se(err-e0),d_rmse=rm_(err)-rm_(e0),d_rmse_se=sd(apply(IX,2,\(j) rm_(err[j])-rm_(e0[j])))),by=by_]; setnames(R,4:7,paste0(names(R)[4:7],sfx)); R }
O <- merge(O,pd("main",""),by=by_,all.x=TRUE); O <- merge(O,pd("table truth, no draw","_vs_no_draw")[cell!="main"],by=by_,all.x=TRUE)
W2 <- dcast(D[el%in%c("FLARES","STACKS")],setup+cell+rep~el,value.var="err"); FS <- W2[,.(flare_stack_error_cor=cor(FLARES,STACKS),share_opposite_signs=mean(sign(FLARES)!=sign(STACKS)),share_flares_high_stacks_low=mean(FLARES>0&STACKS<0)),by=.(setup,cell)]
x_ <- \(s,c_,e,k="bias") O[setup==s&cell==c_&el==e][[k]]; b <- "wind_averaged"
RD <- rbindlist(lapply(CS$cell,\(c_){ x <- x_("sharp",c_,"TOTAL","rel_bias"); y <- x_(b,c_,"TOTAL","rel_bias"); f <- x_(b,c_,"FLARES","mean_est")/x_(b,c_,"FLARES","truth"); s <- x_(b,c_,"STACKS","rel_bias"); r <- FS[setup==b&cell==c_]$flare_stack_error_cor
  q <- x_(b,c_,"SRU3")/x_(b,c_,"STACKS"); data.table(cell=c_,sharp_total=x,averaged_total=y,holds_total=x< -0.5&abs(y)<=0.1,flare_ratio=f,stack_rel=s,err_cor=r,holds_compensation=f>=4&f<=6&s<= -0.25&s>= -0.45&r<= -0.7,sru3_share_of_deficit=q,holds_sru3=s<0&q>0.5) }))
# plume rise over the usable hours, central meteorology
m <- MET0[!bad_h]; h5 <- SRC[I5,h]; uh <- pmax(pmax(m$ws,0.5)*(pmax(h5,10)/10)^pexp[m$cls],1); FB <- \(d,vs,Ts) 9.81*vs*d^2*(Ts-288)/(4*Ts); RI <- \(F) rise(F,uh,m$cls)
pr <- \(n,d,vs,Ts){ z <- RI(FB(d,vs,Ts)); data.table(case=n,d=d,vs=vs,Ts=Ts,buoyancy_flux=FB(d,vs,Ts),rise_mean=mean(z),rise_median=median(z),rise_p10=quantile(z,.1),rise_p90=quantile(z,.9),effective_height_mean=h5+mean(z),share_vs_below_1.5u=mean(vs<1.5*uh)) }
set.seed(1); dr <- data.table(d=runif(1000,.24,1.5),vs=runif(1000,3,15),Ts=runif(1000,900,1100)); dr[,mr:=mapply(\(d,vs,Ts) mean(RI(FB(d,vs,Ts))),d,vs,Ts)]
PR <- rbind(pr("source table",SRC[I5,d],SRC[I5,vs],SRC[I5,Ts]),pr("2021 report",REP$d,REP$vs,REP$Ts)); PR[,share_of_draws_with_lower_mean_rise:=sapply(rise_mean,\(x) mean(dr$mr<x))]
PR[,`:=`(mean_footprint_sharp=sapply(INV,\(k) mean(k$G[!bad_h,,I5])),mean_footprint_averaged=sapply(INV,\(k) mean(k$GB[!bad_h,,I5])))]
n <- "sru3_stack"; put(O,n,"bias.csv"); put(FS,n,"flare_stack.csv"); put(RD,n,"readings.csv"); put(PR,n,"plume_rise.csv"); put(D[,.(setup,cell,rep,el,truth=signif(truth,7),est=signif(est,7))],n,"reps.csv")
options(width=250); rn <- \(d) d[,lapply(.SD,\(x) if(is.numeric(x)) round(x,3) else x)]; print(rn(O[el%in%c("SRU3","FLARES","STACKS","TOTAL"),1:9])); print(rn(RD)); print(rn(PR))
