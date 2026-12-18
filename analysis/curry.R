# 库里的 10 投 7 中。运行 source("curry.R", encoding="UTF-8")，只需基础 R。
# 老鹰客场对勇士，当地时间 2024-11-20。个人投篮顺序来自 NBA Data Archive。
# 比赛统计 https://www.nba.com/game/0022400258/box-score
# 球员 201939，比赛 0022400258。运动战出手允许跨节，不包括罚球。
# 在完整复现包中从 shots.csv 重取逐投记录。仅有本脚本时用核验过的命中序列演示枚举。
curry <- local({
  recorded <- c(0L,1L,1L,1L,1L,0L,0L,1L,1L,1L)
  if (file.exists("shots.csv")) {
    log <- read.csv("shots.csv", colClasses="integer")
    ex <- log[log$game==22400258L & log$player==201939L, ]
    ex <- ex[order(ex$period,-ex$min,-ex$sec,ex$event), ]
    ex$shot <- seq_len(nrow(ex))
    rownames(ex) <- NULL
    hit <- ex$hit
    stopifnot(identical(hit,recorded),!anyDuplicated(ex$event),
              sum(ex$pts==3L)==6L,sum(ex$pts==3L & hit==1L)==4L)
    write.csv(ex[c("shot",names(log))],"example.csv",row.names=FALSE)
  } else {
    message("No shots.csv. Using the documented hit sequence for enumeration only.")
    hit <- recorded
  }
  # 窗口相互重叠，长度为 L 的连续命中段贡献 max(L-2, 0) 个窗口。
  n <- length(hit)
  m <- sum(hit)
  j <- seq_len(n-2L)
  starts <- function(x) j[x[j]*x[j+1L]*x[j+2L]==1L]
  w <- starts(hit)
  obs <- length(w)
  # 只选择命中位置。每条二元序列在零假设下等可能，直接穷举，无须随机数。
  paths <- t(combn(seq_len(n),m,function(pos) as.integer(seq_len(n) %in% pos)))
  colnames(paths) <- paste0("shot",seq_len(n))
  triples <- apply(paths,1L,function(x) length(starts(x)))
  k <- 0:(m-2L)
  freq <- tabulate(triples+1L,nbins=length(k))
  N <- nrow(paths)
  dist <- data.frame(triples=k,arrangements=freq,probability=freq/N,
                     at_least_observed=(k>=obs))
  mu <- (n-2L)*choose(m,3L)/choose(n,3L)
  ge <- sum(triples>=obs)
  # 精确上尾含等号。这里的 52/120 与全赛季蒙特卡罗检验分开计算。
  summary <- data.frame(attempts=n,makes=m,windows=length(j),observed=obs,
                        expected=mu,ge=ge,total=N,p_upper=ge/N)
  stopifnot(identical(w,c(2L,3L,8L)),obs==3L,N==choose(n,m),N==120L,
            !anyDuplicated(as.data.frame(paths)),all(rowSums(paths)==m),
            identical(freq,c(4L,24L,40L,36L,12L,4L)),ge==52L,
            abs(mu-7/3)<1e-12,abs(mean(triples)-mu)<1e-12)
  write.csv(data.frame(paths,triples),"orders.csv",row.names=FALSE)
  write.csv(dist,"curry_distribution.csv",row.names=FALSE)
  write.csv(summary,"curry_summary.csv",row.names=FALSE)
  list(hit=hit,starts=w,dist=dist,summary=summary)
})
print(curry$summary)
print(curry$dist)

# 在当前绘图设备上画两页。由 nba.R 写入 figures.pdf 的第 4、5 页。
plot_curry <- function(case=curry) {
  ink <- "#162D42"
  blue <- "#176782"
  orange <- "#BD471F"
  n <- length(case$hit)
  w <- case$starts
  plot.new()
  plot.window(xlim=c(0.45,n+.55),ylim=c(0,3.4))
  title(main="Stephen Curry, Atlanta at Golden State, Nov 20, 2024")
  points(seq_len(n),rep(1.8,n),pch=21,cex=2.7,lwd=1.5,col=ink,
         bg=ifelse(case$hit==1L,orange,"white"))
  text(seq_len(n),rep(1.24,n),ifelse(case$hit==1L,"Make","Miss"),col=ink)
  ypos <- c(2.4,0.76,2.4)
  segments(w,ypos,w+2L,ypos,col=blue,lwd=2)
  text(w+1L,ypos+c(.4,-.4,.4),sprintf("Shots %d to %d",w,w+2L),col=blue)
  d <- case$dist
  colors <- ifelse(d$at_least_observed,orange,blue)
  pos <- barplot(d$arrangements,names.arg=d$triples,col=colors,border=NA,
                 xlab="Three-hit windows",ylab="Arrangements",ylim=c(0,49),
                 main="All 120 orders of 7 makes in 10 shots")
  text(pos,d$arrangements+2.7,d$arrangements,col=ink,font=2)
  legend("topright",legend=sprintf("At least 3: %d/%d (%.2f%%)",
         case$summary$ge,case$summary$total,100*case$summary$p_upper),
         bty="n",text.col=orange,cex=.93)
}
