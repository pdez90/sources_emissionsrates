# Shared AMT-style settings for manuscript-2 figures: sans-serif, 8 pt, Okabe-Ito colour-blind-safe palette, widths 8.3 / 17 cm.
suppressMessages({library(data.table); library(ggplot2); library(patchwork)})
FIG <- "figures/paper2_v2"; dir.create(FIG,showWarnings=FALSE,recursive=TRUE)
OI <- c(black="#000000",orange="#E69F00",sky="#56B4E9",green="#009E73",yellow="#F0E442",blue="#0072B2",vermillion="#D55E00",purple="#CC79A7",grey="#999999")
theme_amt <- function(base=8) theme_bw(base_size=base,base_family="sans") %+replace%
  theme(panel.grid.minor=element_blank(),panel.grid.major=element_line(colour="grey90",linewidth=0.25),strip.background=element_blank(),
        strip.text=element_text(size=base,face="plain",hjust=0),legend.key.size=unit(3,"mm"),legend.title=element_text(size=base),
        legend.text=element_text(size=base-1),plot.tag=element_text(size=base+1,face="bold"),axis.title=element_text(size=base))
save_fig <- function(p,name,width_cm,height_cm,data=NULL){
  ggsave(file.path(FIG,paste0(name,".pdf")),p,width=width_cm,height=height_cm,units="cm",device=cairo_pdf)
  ggsave(file.path(FIG,paste0(name,".png")),p,width=width_cm,height=height_cm,units="cm",dpi=300,device=ragg::agg_png)
  if(!is.null(data)) fwrite(data,file.path(FIG,paste0(name,"_data.csv"))); cat("saved",name,"\n") }
tags <- function() plot_annotation(tag_levels="a",tag_prefix="(",tag_suffix=")")
