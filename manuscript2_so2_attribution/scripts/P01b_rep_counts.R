# P01b: count replicates in every saved replicate file (finding G). Writes results/P/P01/P01_G_replicate_counts.csv
library(data.table); out <- list()
walk <- function(x,path,f){ if(is.data.frame(x)){ if(all(c("rep")%in%names(x))){ by <- intersect(c("case"),names(x)); 
      n <- if(length(by)) x[,.(reps=uniqueN(rep)),by=by] else data.table(case=NA_character_,reps=uniqueN(x$rep)); out[[length(out)+1]] <<- cbind(file=f,path=path,n) }; return() }
  if(is.list(x)) for(k in names(x)) if(!is.null(k)&&nzchar(k)) walk(x[[k]],paste(path,k,sep="/"),f) }
fs <- list.files("results",pattern="\\.rds$",recursive=TRUE,full.names=TRUE); fs <- fs[file.size(fs)<3e8]
for(f in fs){ x <- tryCatch(readRDS(f),error=function(e) NULL); if(!is.null(x)) walk(x,"",f) }
O <- unique(rbindlist(out,fill=TRUE)[,.(file,case,reps)]); O <- O[,.(min_reps=min(reps),max_reps=max(reps),n_cases=.N),by=.(file,case)]
fwrite(O,"results/P/P01/P01_G_replicate_counts.csv"); print(O[,.(file,case,min_reps,max_reps)][order(min_reps)][1:min(.N,40)])
