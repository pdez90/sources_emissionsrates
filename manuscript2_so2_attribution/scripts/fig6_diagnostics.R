# Fig 6: failure diagnostics. (a) AUC of each diagnostic on the development set, 12 other conditions and a base-design replicate; (b) ROC curves of the combined score.
source("scripts/figure_theme.R"); source("scripts/diagnostics_score.R"); PO <- "Pooled, 12 conditions and a base-design replicate"; DV <- "Development (test half)"; SH <- "Sharp-plume truth"; W1 <- "Fixed 10\u00b0 wind error"
R <- fread("results/diagnostics/validation_performance.csv"); P <- fread("results/diagnostics/development_performance.csv"); R[,dev_AUC:=P$AUC_test[match(diagnostic,P$diagnostic)]]
dl <- c(D1_neg_count="Negative estimates (count)",D1_neg_size="Negative estimates (size)",D2_heldout_r="Held-out skill",D3_wind_sens="Wind-error sensitivity",D4_disp_disagree="Dispersion sensitivity",
  D5_omit_sru3="Omit-SRU3 sensitivity",D6_sector_ratio="Wind-sector residuals",D7_h25_vs_cems="H-25 vs CEMS",combined="Combined (all)",`combined without CEMS`="Combined (without CEMS)"); stopifnot(all(R$diagnostic%in%names(dl)))
R[,diag:=factor(dl[diagnostic],rev(dl))][,grp:=fcase(condition=="POOLED",PO,condition=="sharp_truth",SH,condition=="wind_10",W1,default="Other conditions")]; dev <- unique(R[,.(diag,dev_AUC)])
wrap <- \(x) sub("conditions and a","conditions\nand a",x); k4 <- c(DV,PO,SH,W1); cl <- setNames(unname(OI[c("black","blue","vermillion","orange")]),k4)
a <- ggplot(R[condition!="POOLED"],aes(AUC,diag))+geom_vline(xintercept=0.5,colour="grey60",linewidth=0.3)+geom_point(data=R[grp=="Other conditions"],colour="grey70",size=0.9)+
  geom_point(data=R[grp%in%c(SH,W1)],aes(colour=grp,shape=grp),size=1.6)+geom_errorbar(data=R[condition=="POOLED"],aes(xmin=AUC_lo,xmax=AUC_hi),orientation="y",width=0,colour=OI[["blue"]],linewidth=0.6)+
  geom_point(data=R[condition=="POOLED"],aes(colour=grp,shape=grp),size=1.8)+geom_point(data=dev,aes(dev_AUC,diag,colour=DV,shape=DV),size=1.8)+
  scale_colour_manual(values=cl,breaks=k4,name=NULL,labels=wrap)+scale_shape_manual(values=setNames(c(4,16,17,15),k4),breaks=k4,name=NULL,labels=wrap)+
  scale_x_continuous(limits=c(0,1))+labs(x="AUC (grey: other independent conditions)",y=NULL)+theme_amt()+theme(legend.position="bottom")+guides(colour=guide_legend(nrow=2),shape=guide_legend(nrow=2))
rc <- function(f,s,lab){ r <- roc(f,s,quiet=TRUE,direction="<"); data.table(set=sprintf("%s (AUC %.2f)",lab,as.numeric(auc(r))),fpr=1-r$specificities,tpr=r$sensitivities)[order(fpr,tpr)] }
D <- SC$D; N <- SC$N; sN <- SC$sN$combined; ev <- D$rep%%2==0; one <- \(cn,lab){ i <- N$condition==cn; rc(N$fail[i],sN[i],lab) }
RC <- rbind(rc(D$fail[ev],SC$sD$combined[ev],DV),rc(N$fail,sN,PO),one("sharp_truth",SH),one("wind_10",W1)); RC[,set:=factor(set,unique(set))]
b <- ggplot(RC,aes(fpr,tpr,colour=set,linetype=set))+geom_abline(colour="grey60",linewidth=0.3)+geom_step(linewidth=0.5)+coord_equal()+scale_colour_manual(values=unname(cl),name=NULL,labels=wrap)+
  scale_linetype_manual(values=c("solid","solid","22","42"),name=NULL,labels=wrap)+labs(x="False-alarm rate",y="Detection rate (failed inversions flagged)")+theme_amt()+theme(legend.position="bottom")+guides(colour=guide_legend(ncol=1),linetype=guide_legend(ncol=1))
save_fig((a|b)+plot_layout(widths=c(1.15,1))+tags(),"fig6_diagnostics",17,11,R[,.(condition,label,diagnostic,AUC,AUC_lo,AUC_hi,false_alarm,miss,failure_rate,development_AUC=dev_AUC)]); fwrite(RC,file.path(FIG,"fig6_diagnostics_roc.csv"))
