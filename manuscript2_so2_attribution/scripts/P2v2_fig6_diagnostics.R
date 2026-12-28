# Fig 6 v2 (P series, 28 Dec 2026): failure diagnostics with the corrected engine and corrected omission check D5 (results/P/P04).
# Main file: development set and the 12 conditions and a base-design replicate (G1), all with NEI 2023 positions. Second file (_mixed): development set and 12 conditions with the
# original positions, G1 with NEI positions (the paper's earlier design). Combinations refitted on the development odd half (frozen, as N18).
source("scripts/P2v2_theme.R"); suppressMessages(library(pROC))
dg <- c("D1_neg_count","D1_neg_size","D2_heldout_r","D3_wind_sens","D4_disp_disagree","D5_omit_sru3","D6_sector_ratio","D7_h25_vs_cems"); nd <- setdiff(dg,"D7_h25_vs_cems")
PF <- fread("results/P/P04/P04_N18_performance_v2.csv"); P10 <- fread("results/P/P04/P04_N10_performance_v2.csv")
draw6 <- function(dev,setname,files,name){
R <- PF[set==setname]; R[,N10_AUC:=P10[development_geometry==dev]$AUC_test[match(diagnostic,P10[development_geometry==dev]$diagnostic)]]
fam <- rbindlist(lapply(files,fread))[,.(label=label[1]),by=family]
D10a <- fread(sprintf("results/P/P04/P04_N10_sim_replicates_%s.csv",dev)); D10a[,fail:=abs(total/true_total-1)>0.25]; trn <- D10a$rep%%2==1
Z0 <- as.data.frame(D10a[,..dg]); Z0[is.na(Z0)] <- 0; mu0 <- colMeans(Z0); sd0 <- apply(Z0,2,sd)
sc <- function(X){ Z <- as.data.frame(X[,..dg]); Z[is.na(Z)] <- 0; as.data.frame(sweep(sweep(Z,2,mu0),2,sd0,"/")) }
fz <- list(fitA=glm(fail~.,data=cbind(fail=D10a$fail,sc(D10a))[trn,],family=binomial))
dl <- c(D1_neg_count="Negative estimates (count)",D1_neg_size="Negative estimates (size)",D2_heldout_r="Held-out skill",D3_wind_sens="Wind-error sensitivity",
  D4_disp_disagree="Dispersion sensitivity",D5_omit_sru3="Omit-SRU3 sensitivity",D6_sector_ratio="Wind-sector residuals",D7_h25_vs_cems="H-25 vs CEMS",
  `logistic combination (all)`="Combined (all)",`logistic combination (without CEMS check D7)`="Combined (without CEMS)")
R[,diag:=factor(dl[diagnostic],rev(dl))]; W2L <- "W2: fixed 10\u00b0 wind error"; DV <- "Development (N10 test half)"; PO <- "Pooled, 12 conditions and a base-design replicate"; P1L <- "P1: sharp-plume truth"
R[,grp:=fcase(family=="POOLED","Pooled, 12 conditions and a base-design replicate",family=="P1","P1: sharp-plume truth",family=="W2",W2L,default="Other conditions")]
dev <- unique(R[,.(diag,N10_AUC)])
a <- ggplot(R[family!="POOLED"],aes(AUC,diag))+geom_vline(xintercept=0.5,colour="grey60",linewidth=0.3)+
  geom_point(data=R[grp=="Other conditions"],colour="grey70",size=0.9)+
  geom_point(data=R[grp%in%c(P1L,W2L)],aes(colour=grp,shape=grp),size=1.6)+
  geom_errorbarh(data=R[family=="POOLED"],aes(xmin=AUC_lo,xmax=AUC_hi),height=0,colour=OI[["blue"]],linewidth=0.6)+
  geom_point(data=R[family=="POOLED"],aes(colour="Pooled, 12 conditions and a base-design replicate",shape="Pooled, 12 conditions and a base-design replicate"),size=1.8)+
  geom_point(data=dev,aes(N10_AUC,diag,colour="Development (N10 test half)",shape="Development (N10 test half)"),size=1.8)+
  scale_colour_manual(values=setNames(unname(OI[c("black","blue","vermillion","orange")]),c(DV,PO,P1L,W2L)),name=NULL,labels=\(x) sub("conditions and a","conditions\nand a",x))+
  scale_shape_manual(values=setNames(c(4,16,17,15),c(DV,PO,P1L,W2L)),name=NULL,labels=\(x) sub("conditions and a","conditions\nand a",x))+
  scale_x_continuous(limits=c(0,1))+labs(x="AUC (grey: other independent conditions)",y=NULL)+theme_amt()+theme(legend.position="bottom")+guides(colour=guide_legend(nrow=2))
# ROC curves of the frozen combined score
D10 <- D10a[rep%%2==0]
N <- rbindlist(lapply(files,fread),fill=TRUE); N[,fail:=abs(total/true_total-1)>0.25]
rc <- function(f,s,lab){ r <- roc(f,s,quiet=TRUE,direction="<"); data.table(set=sprintf("%s (AUC %.2f)",lab,as.numeric(auc(r))),fpr=1-r$specificities,tpr=r$sensitivities)[order(fpr,tpr)] }
RC <- rbind(rc(D10$fail,predict(fz$fitA,sc(D10)),"Development"),rc(N$fail,predict(fz$fitA,sc(N)),"Pooled, 12 conditions and a base-design replicate"),
  rc(N[family=="P1"]$fail,predict(fz$fitA,sc(N[family=="P1"])),"P1 sharp-plume truth"),rc(N[family=="W2"]$fail,predict(fz$fitA,sc(N[family=="W2"])),"W2 fixed 10\u00b0"))
RC[,set:=factor(set,unique(set))]
b <- ggplot(RC,aes(fpr,tpr,colour=set,linetype=set))+geom_abline(colour="grey60",linewidth=0.3)+geom_step(linewidth=0.5)+coord_equal()+
  scale_colour_manual(values=unname(OI[c("black","blue","vermillion","orange")]),name=NULL,labels=\(x) sub("conditions and a","conditions\nand a",x))+scale_linetype_manual(values=c("solid","solid","22","42"),name=NULL,labels=\(x) sub("conditions and a","conditions\nand a",x))+
  labs(x="False-alarm rate",y="Detection rate (failed inversions flagged)")+theme_amt()+theme(legend.position="bottom")+guides(colour=guide_legend(ncol=1),linetype=guide_legend(ncol=1))
p <- (a|b)+plot_layout(widths=c(1.15,1))+tags()
save_fig(p,name,17,11,R[,.(family,label=fifelse(family=="POOLED","pooled",fam$label[match(family,fam$family)]),diagnostic,AUC,AUC_lo,AUC_hi,false_alarm,miss,failure_rate,N10_AUC)])
fwrite(RC,file.path(FIG,paste0(name,"_roc.csv"))) }

draw6("nei","all_nei",c("results/P/P04/P04_N18_replicates_sim_nei.csv","results/P/P04/P04_N18_replicates_simG_nei.csv"),"fig6_diagnostics")
draw6("old","mixed",c("results/P/P04/P04_N18_replicates_sim_old.csv","results/P/P04/P04_N18_replicates_simG_nei.csv"),"fig6_diagnostics_mixed")
