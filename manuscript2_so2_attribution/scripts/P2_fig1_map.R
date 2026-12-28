# Fig 1: refinery sources (NEI 2023 positions for H-25 and SRU3), 9 SO\u2082 monitors, wind stations. Plain local coordinates, no base tiles.
options(M.nei2023pos=TRUE); source("scripts/P2_theme.R")
L2 <- readRDS("data/L/L02_G_central.rds"); R0 <- as.data.table(L2$R)
src <- data.table(name=c("F1 (Plant 1 main flare)","GBR flare","C005 (Plant 2 flare)","H-25 stack","No. 3 SRU incinerator (SRU3)"),short=c("F1","GBR","C005","H-25","SRU3"),
  lat=c(39.80441,39.80459,39.80098,39.804306,39.802331),lon=c(-104.95129,-104.94848,-104.94685,-104.945188,-104.944633),type=c("Flare","Flare","Flare","Stack","Stack"))
mon <- R0[,.(name=fcase(site=="0013001","Welby 0013001",site=="0310026","La Casa 0310026",default=site),lat=la,lon=lo,type=fifelse(grepl("^CM",site),"SO\u2082 monitor (community, CCND)","SO\u2082 monitor (EPA AQS)"))]
met <- data.table(name=c("Welby 08-001-3001","La Casa 08-031-0026","08-031-0027","08-031-0028"),lat=c(39.838119,39.77949,39.73217,39.7861),lon=c(-104.94984,-105.00518,-105.0153,-104.9886),
  type=c("Wind: Welby (primary)",rep("Wind: fill sites (gaps)",3)))
o <- c(39.8030,-104.9475); k <- function(d) d[,`:=`(x=(lon-o[2])*111.32*cos(o[1]*pi/180),y=(lat-o[1])*110.57)]
for(d in list(src,mon,met)) k(d)
P <- rbind(src[,.(layer="source",name=short,type,x,y,lat,lon)],mon[,.(layer="monitor",name,type,x,y,lat,lon)],met[,.(layer="met",name,type,x,y,lat,lon)])
EPA <- "SO\u2082 monitor (EPA AQS)"; CCN <- "SO\u2082 monitor (community, CCND)"; WW <- "Wind: Welby (primary)"; WF <- "Wind: fill sites (gaps)"
lv <- c("Flare","Stack",EPA,CCN,WW,WF); lab <- c("Flare","Stack","SO\u2082 monitor, EPA","SO\u2082 monitor, community (CCND)","Wind: Welby (primary)","Wind: fill sites (gaps)")
shp <- setNames(c(24,22,21,21,4,3),lv); col <- setNames(unname(c(OI[["vermillion"]],OI[["blue"]],"black","black",OI[["purple"]],OI[["grey"]])),lv)
fil <- setNames(unname(c(OI[["vermillion"]],OI[["blue"]],"white","black",NA,NA)),lv); stopifnot(all(P$type%in%lv))
arrow_sb <- function(x0,y0,len) list(annotate("segment",x=x0,xend=x0+len,y=y0,yend=y0,linewidth=0.5),annotate("text",x=x0+len/2,y=y0+0.25,label=paste(len,"km"),size=2.5),
  annotate("segment",x=x0+len+0.8,xend=x0+len+0.8,y=y0-0.1,yend=y0+0.9,arrow=arrow(length=unit(1.5,"mm")),linewidth=0.4),annotate("text",x=x0+len+0.8,y=y0+1.2,label="N",size=2.6))
a <- ggplot(P[layer!="source"|TRUE],aes(x,y,shape=type,colour=type,fill=type))+annotate("rect",xmin=-0.6,xmax=0.6,ymin=-0.45,ymax=0.45,fill=NA,colour="grey40",linetype="dashed",linewidth=0.3)+
  geom_point(data=P[layer!="met"],size=1.8,stroke=0.6)+geom_point(data=P[layer=="met"],size=2.2,stroke=0.8)+ggrepel::geom_text_repel(data=P[layer=="monitor"],aes(label=name),size=2.2,colour="grey20",min.segment.length=Inf,box.padding=0.15,point.padding=0.25,seed=1,show.legend=FALSE)+
  ggrepel::geom_text_repel(data=P[layer=="met"&!grepl("Welby|La Casa",name)],aes(label=sub("08-","",name)),size=2.2,colour="grey20",min.segment.length=Inf,box.padding=0.15,point.padding=0.25,seed=2,show.legend=FALSE)+
  scale_shape_manual(values=shp,breaks=lv,labels=lab,name=NULL)+scale_colour_manual(values=col,breaks=lv,labels=lab,name=NULL)+scale_fill_manual(values=fil,breaks=lv,labels=lab,name=NULL)+arrow_sb(0.5,-7.4,2)+
  coord_equal()+labs(x="Distance east of refinery (km)",y="Distance north of refinery (km)")+theme_amt()+theme(legend.position="bottom")+guides(shape=guide_legend(ncol=2))
b <- ggplot(P[layer=="source"],aes(x*1000,y*1000,shape=type,colour=type,fill=type))+geom_point(size=2.2,stroke=0.6,show.legend=FALSE)+
  geom_text(aes(label=name),nudge_y=60,size=2.4,colour="grey15")+scale_shape_manual(values=shp)+scale_colour_manual(values=col)+scale_fill_manual(values=fil)+
  annotate("segment",x=250,xend=450,y=-360,yend=-360,linewidth=0.5)+annotate("text",x=350,y=-330,label="200 m",size=2.5)+
  coord_equal(xlim=c(-600,600),ylim=c(-450,450))+labs(x="East (m)",y="North (m)")+theme_amt()
p <- a+b+plot_layout(widths=c(1.25,1))+tags()
save_fig(p,"fig1_map",17,11,P)
