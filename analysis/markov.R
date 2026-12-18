# 两连中能否延续？2024–25 常规赛的补充分析（事后探索）。
# 在 NBA_Triples 目录运行 source("markov.R", encoding="UTF-8")，只用 R 自带包。
# H 为命中，M 为未中。比较 HH 与 MH 之后的下一投。这里的 MH 是先失后中。
# 零假设为每名球员每场内时间齐次的一阶马尔可夫链，组间独立。
# 条件检验的思路见 Besag & Mondal (2013), doi:10.1111/biom.12009。
# 固定每组首两投、末两投和相邻转移计数。本脚本的间隙计数与选用的统计量见方案第 7–8 页。
d <- read.csv("shots.csv",colClasses="integer")
stopifnot(nrow(d)==219527L,!anyNA(d),all(d$hit %in% 0:1),!anyDuplicated(d[c("game","event")]))
d$clock <- d$period*1000L - 60L*d$min - d$sec
d <- d[order(d$game,d$player,d$clock,d$event),]
g <- cumsum(c(TRUE,diff(d$game)!=0L | diff(d$player)!=0L))
x <- d$hit
sizes <- tabulate(g)
end <- cumsum(sizes)
first <- end-sizes+1L
at <- which(sizes>=3L)
i <- which(head(g,-2L)==tail(g,-2L))
j <- which(diff(g)==0L)
tied <- unique(g[j[d$clock[j]==d$clock[j+1L]]])
tot <- function(id) tabulate(id,nbins=length(sizes))[at]
b <- tot(g[j[x[j]+x[j+1L]==2L]])               # 全部 HH 对数，含可能位于结尾的一对
m <- tot(g[x==1L])
tt <- tot(g[i[x[i]+x[i+1L]+x[i+2L]==3L]])
l <- first[at]; r <- end[at]
a <- x[l]+x[r]                                 # 命中间隙中有几个端点被固定
f <- x[l]*x[l+1L]+x[r-1L]*x[r]                # 固定端点中有几个是 1
stopifnot(sum(tt)==17853L,sum(b)==42606L,all(tt<=b),length(i)==171434L)

# 记 m 个命中之间的 m-1 个间隙为 1（连续）或 0（中间有未中），恰有 b 个 1。
# T 为该间隙串中相邻的 11 对数。若 1 分作 h 段，则 T=b-h。
# 给定间隙串后，未中的分配数和间隙的具体位置无关。因此可只数间隙串。
# 例外是没有 1 或没有 0 时，T 已唯一确定，直接单独处理。
# 一般情形有 z=m-1-b 个 0，把 1 段放入 z+1 个槽。两端共约束 a 个槽，强制占用 f 个。
# 权数 C(b-1,h-1)*C(z+1-a,h-f) = C(b-1,T)*C(m-b-a,b-f-T)。
# 故 T 的条件零分布是从 m-1-a 个对象（其中 b-1 个成功）中取 b-f 个的超几何。
hg <- b>0L & b<m-1L
K <- ifelse(hg,b-1L,0L)
J <- ifelse(hg,m-b-a,0L)
D <- ifelse(hg,b-f,0L)
stopifnot(all(K>=0),all(J>=0),all(D>=0),all(K+J>=D))
low <- ifelse(hg,pmax(D-J,0L),pmax(b-1L,0L))
high <- ifelse(hg,pmin(D,K),low)
free <- high>low
stopifnot(all(low<=tt & tt<=high))
means <- as.numeric(low)
means[free] <- (D*K/(K+J))[free]
vv <- numeric(length(tt))
vv[free] <- (D*K*J*(K+J-D)/((K+J)^2*(K+J-1)))[free]
blocks <- data.frame(game=d$game[l],player=d$player[l],n=sizes[at],makes=m,
  hh_pairs=b,hh_chances=b-x[r-1L]*x[r],pinned=a,pinned_ones=f,
  observed=tt,minimum=low,maximum=high,expected=means,variance=vv,
  variable=free,tied=at %in% tied)
write.csv(blocks,"markov_groups.csv",row.names=FALSE)
# 参数相同的组共用一个概率向量，逐项直接卷积，避免极小尾部受 FFT 舍入影响。
polymul <- function(p,q) {
  out <- numeric(length(p)+length(q)-1L)
  for(u in seq_along(q)){
    z <- u:(u+length(p)-1L)
    out[z] <- out[z]+q[u]*p
  }
  out
}
null_law <- function(use) {
  s <- which(free & use)
  p <- 1
  key <- paste(K[s],J[s],D[s],sep="/")
  sets <- split(s,key)
  sets <- sets[order(vapply(sets,function(z) high[z[1]]-low[z[1]],numeric(1L)),decreasing=TRUE)]
  for(k in sets){
    ix <- k[1L]
    q <- dhyper(low[ix]:high[ix],K[ix],J[ix],D[ix])
    stopifnot(abs(sum(q)-1)<1e-10)
    for(w in k) p <- polymul(p,q)
  }
  total <- sum(low[use]):sum(high[use])
  stopifnot(length(p)==length(total),abs(sum(p)-1)<1e-8,all(p>=0))
  list(total=total,mass=p/sum(p))
}

# 备择模型只给 HH 之后的命中对数优势增加一个共同的 theta。
# 对第 3 投起的每一投，logit P(H) = alpha_g + gamma_g*前一投命中 + theta*前两投全中。
# 前两投、末两投和转移表给定后，除 theta*T 外各项都不随允许的排列改变。
# 条件似然正比于 exp(theta*Tobs)/sum_t P0(t)*exp(theta*t)。
# 因而可求条件最大似然估计，用包含端点的上、下尾各 0.025 反演保守的等尾区间。
fit_model <- function(use,label){
  p0 <- null_law(use)
  t <- p0$total; p <- p0$mass
  observed <- sum(tt[use])
  mu <- sum(means[use]); sd0 <- sqrt(sum(vv[use]))
  stopifnot(abs(sum(p*t)-mu)<1e-7,abs(sum((t-mu)^2*p)-sd0^2)<1e-6)
  pos <- p>0; lp <- log(p[pos]); diff0 <- t[pos]-observed
  probs <- function(theta){
    h <- lp+theta*diff0
    w <- exp(h-max(h))
    w/sum(w)
  }
  solve1 <- function(fun) uniroot(function(th) fun(probs(th)),c(-0.5,0.5),tol=1e-11)$root
  th <- solve1(function(pr) sum(diff0*pr))
  left <- solve1(function(pr) sum(pr[diff0>=0])-.025)
  right <- solve1(function(pr) sum(pr[diff0<=0])-.025)
  q <- t[match(TRUE,cumsum(p)>=.025)]
  q2 <- t[match(TRUE,cumsum(p)>=.975)]
  ans <- data.frame(sample=label,groups=sum(use),active=sum(free & use),
         active_players=length(unique(blocks$player[free & use])),
         active_games=length(unique(blocks$game[free & use])),
         fixed_triples=sum(tt[!free & use]),hh_pairs=sum(b[use]),
         hh_chances=sum(blocks$hh_chances[use]),observed=observed,
         expected=mu,delta=observed-mu,sd=sd0,z=(observed-mu)/sd0,
         q025=q,q975=q2,upper=sum(p[t>=observed]),lower=sum(p[t<=observed]),
         two_abs=sum(p[abs(t-mu)>=abs(observed-mu)]),
         theta=th,odds=exp(th),lo=exp(left),hi=exp(right))
  if(label=="all"){
    # 只截取展示区间，检验和置信区间使用完整的数值分布。
    plot_rows <- abs(t-mu)<6*sd0
    write.csv(data.frame(total=t[plot_rows],mass=p[plot_rows]),"markov_curve.csv",row.names=FALSE)
    grid <- seq(.87,1.04,by=.001)
    ll <- function(theta){
      h <- lp+theta*diff0; z <- max(h)
      -z-log(sum(exp(h-z)))
    }
    relative <- exp(vapply(log(grid),ll,0.0)-ll(th))
    write.csv(data.frame(odds=grid,relative=relative),"markov_likelihood.csv",row.names=FALSE)
  }
  ans
}
res <- rbind(fit_model(rep(TRUE,length(at)),"all"),fit_model(!blocks$tied,"no_ties"))
write.csv(res,"markov_results.csv",row.names=FALSE)
print(res)

# 与完全不按球员或比赛分组的比例并列，切勿把两个分母当独立二项样本。
tab <- do.call(rbind,lapply(1:0,function(k){
  ix <- i[x[i]==k & x[i+1L]==1L]
  data.frame(history=if(k==1L) "HH" else "MH",chances=length(ix),
             made=sum(x[ix+2L]),missed=sum(1L-x[ix+2L]),rate=mean(x[ix+2L]))
}))
stopifnot(tab$made[1]==sum(tt), tab$chances[1]==sum(blocks$hh_chances))
write.csv(tab,"markov_raw.csv",row.names=FALSE)
print(tab)
# 核对库里的条件样本空间。10 投 7 中有 120 种顺序，本次补充分析只保留其中 5 种。
case <- x[d$game==22400258L & d$player==201939L]
stat <- function(y) {
  n0 <- length(y); a0 <- y[-n0]*y[-1L]
  c(hh=sum(a0),t=sum(head(a0,-1L)*tail(a0,-1L)))
}
seqs <- t(combn(1:10,7,function(a) as.integer(1:10 %in% a)))
getOK <- function(y) all(y[c(1,2,9,10)]==case[c(1,2,9,10)]) && stat(y)[1L]==stat(case)[1L]
ok <- seqs[apply(seqs,1,getOK),,drop=FALSE]
cu <- data.frame(sequence=apply(ok,1,paste0,collapse=""),t(apply(ok,1,stat)),
                 actual=apply(ok,1,function(z) all(z==case)))
stopifnot(nrow(cu)==5L,sum(cu$t==3)==4L,sum(cu$t==4)==1L,cu$t[cu$actual]==3L)
write.csv(cu,"markov_curry.csv",row.names=FALSE)
print(cu)
capture.output(tab,res,cu,sessionInfo(),file="markov_output.txt")
# 图左是离散零分布，图右是参数的相对似然。等尾区间通过反演两端检验得到。
cv <- read.csv("markov_curve.csv"); pr <- read.csv("markov_likelihood.csv")
blue <- "#176782"; red <- "#B74213"; ink <- "#10283F"
pdf("markov_figures.pdf",width=9.5,height=4.35,family="Helvetica",useDingbats=FALSE)
par(mfrow=c(1,2),bty="n",las=1,mar=c(4.5,5.45,3,1.1),mgp=c(2.4,.62,0),
    col.axis=ink,col.main=ink,col.lab=ink,cex=.92)
plot(cv$total,100*cv$mass,type="l",lwd=2.2,col=blue,
     main="First-order Markov reference",xlab="Three-hit windows",ylab="",ylim=c(0,.96))
mtext("Probability per count (%)",side=2,line=3.6,las=0,col=ink)
segments(res$observed[1],0,res$observed[1],.79,col=red,lwd=2)
segments(res$expected[1],0,res$expected[1],.775,col=ink,lty=2,lwd=1.5)
text(res$observed[1]-15,.90,sprintf("Observed %d",res$observed[1]),col=red,cex=.87)
text(res$expected[1]+20,.865,sprintf("Mean %.2f",res$expected[1]),col=ink,cex=.87)
plot(pr$odds,pr$relative,col=blue,lwd=2.2,type="l",ylim=c(-.32,1.18),yaxt="n",xlab="Common odds ratio (HH vs MH)",
     ylab="Relative likelihood",main="Conditional likelihood")
axis(2,at=seq(0,1,.25),las=1)
segments(1,-.14,1,1.10,lty=2,col=ink)
text(1,.90,"Null",pos=4,col=ink)
points(res$odds[1],1,pch=19,col=red)
text(res$odds[1],1.10,sprintf("Estimate %.3f",res$odds[1]),col=red,cex=.89)
segments(res$lo[1],-.112,res$hi[1],-.112,col=red,lwd=2.1)
segments(c(res$lo[1],res$hi[1]),-.16,c(res$lo[1],res$hi[1]),-.07,col=red,lwd=1.2)
text(res$odds[1],-.232,sprintf("95%% CI  [%.3f, %.3f]",res$lo[1],res$hi[1]),col=red,cex=.87)
dev.off()
