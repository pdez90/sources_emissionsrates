# v2 (P series, 28 Dec 2026): corrected engine M_engine_v2, trimmed-SD measurement error, 2.286 ug/m3 per ppb (results/P/P08/reps).
# Fig 4: compensating errors. Per-replicate flare-sum vs stack-sum error, reference sharp inversion S1 vs wind-averaged 20 deg W (N24, NEI positions,
# seed 24000, 200 reps; results/P/P08/reps/S1_trim.rds, W.rds). Earlier version (M9A setup, tvar from the truth) in figures/paper2/superseded_tvar_truth/.
# with lines of constant refinery-total error; and per-source mean bias (t/yr).
source("scripts/P2v2_theme.R"); R <- list(sharp=readRDS("results/P/P08/reps/S1_trim.rds"),wa20=readRDS("results/P/P08/reps/W_trim.rds")); pl <- c(sharp="Gaussian plume",wa20="Wind-averaged plume (20\u00b0)")
T <- rbindlist(lapply(names(R),\(k){ t <- dcast(R[[k]]$total,rep~el,value.var=c("est","truth")); data.table(plume=pl[[k]],rep=t$rep,eF=t$est_FLARES-t$truth_FLARES,eS=t$est_STACKS-t$truth_STACKS,eT=t$est_TOTAL-t$truth_TOTAL) }))
T[,plume:=factor(plume,pl)]; st <- T[,.(r=cor(eF,eS),opp=mean(sign(eF)!=sign(eS)),bT=mean(eT),sdT=sd(eT)),by=plume]
a <- ggplot(T,aes(eF,eS))+geom_abline(intercept=0,slope=-1,colour="grey30",linewidth=0.4)+geom_abline(intercept=c(-50,50),slope=-1,colour="grey70",linetype="22",linewidth=0.3)+
  geom_hline(yintercept=0,colour="grey80",linewidth=0.3)+geom_vline(xintercept=0,colour="grey80",linewidth=0.3)+
  geom_point(aes(colour=plume),size=0.7,alpha=0.7,stroke=0)+facet_wrap(~plume)+coord_equal()+scale_colour_manual(values=unname(OI[c("vermillion","blue")]),guide="none")+
  geom_text(data=st,aes(x=Inf,y=Inf,label=sprintf("r = %.2f\nopposite sign %.0f%%\ntotal bias %+.0f t/yr",r,100*opp,bT)),hjust=1.05,vjust=1.2,size=2.2,lineheight=0.9)+
  labs(x="Flare-sum error (t/yr)",y="Stack-sum error (t/yr)")+theme_amt()+theme(strip.text=element_text(margin=margin(b=3)))
B <- rbindlist(lapply(names(R),\(k) R[[k]]$gauss[,.(bias=mean(est-truth),truth=mean(truth)),by=el][,plume:=pl[[k]]]))
B <- rbind(B,rbindlist(lapply(names(R),\(k) R[[k]]$total[,.(bias=mean(est-truth),truth=mean(truth)),by=el][,plume:=pl[[k]]])))
B[,el:=factor(el,c("F1","GBR","C005","H-25","SRU3","FLARES","STACKS","TOTAL"),c("F1","GBR","C005","H-25","SRU3","Flares","Stacks","Total"))]; B[,plume:=factor(plume,pl)]
b <- ggplot(B,aes(el,bias,fill=plume))+geom_hline(yintercept=0,colour="grey40",linewidth=0.3)+geom_col(position=position_dodge(width=0.75),width=0.7)+
  geom_vline(xintercept=5.5,colour="grey60",linewidth=0.3,linetype="22")+scale_fill_manual(values=unname(OI[c("vermillion","blue")]),name=NULL)+
  labs(x=NULL,y="Mean bias (t/yr)")+theme_amt()+theme(legend.position="bottom")
p <- a/b+plot_layout(heights=c(1.25,1))+tags()
save_fig(p,"fig4_compensating",17,15,T); fwrite(B,file.path(FIG,"fig4_compensating_bias.csv")); print(st)
