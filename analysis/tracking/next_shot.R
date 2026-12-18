# 探索性分析。两次都进 (HH) 与两次都失 (MM) 后，下一投的条件和实际表现有何区别？
# 工作目录设为 tracking，运行 source("next_shot.R", encoding="UTF-8")。
# 输入文件、时间核查、整组剔除与原分层检验完全一致。只需 R 自带包。
source("prepare.R",local=TRUE,encoding="UTF-8")
train <- kept_day < as.Date("2015-01-01")
hold <- !train
ids <- function(x) length(unique(x))
stopifnot(!any(d$GAME_ID[train] %in% d$GAME_ID[hold]),sum(train)==67942L,sum(hold)==58825L)

# 1. 用较早的场次拟合分段线性的 Logistic 回归。只看当次出手环境，不使用投手或命中历史。
# h(x,k)=(x-k)+，超过折点后可改变斜率。最近防守距离超过 10 英尺的部分截平。
# 三分指示与防守距离交互。保留 0 秒标志。身高单位未经确认，只取相对高矮。
h <- function(x,k) pmax(x-k,0)
D <- d$SHOT_DIST
F <- pmin(d$CLOSE_DEF_DIST,10)
C <- d$SHOT_CLOCK
T3 <- as.integer(d$PTS_TYPE==3L)
X <- data.frame(D,d4=h(D,4),d10=h(D,10),d23=h(D,23),d27=h(D,27),
                T3,F,f2=h(F,2),f4=h(F,4),f6=h(F,6),three_F=T3*F,
                C,c4=h(C,4),zero=as.integer(C==0),
                taller=as.integer(d$DEFENDER_height>d$SHOOTER_height))
tr <- data.frame(made=y[train],X[train,])
fit <- glm(made~., family=binomial(link="logit"),data=tr)
stopifnot(fit$converged, fit$rank==16L, all(is.finite(coef(fit))))
write.csv(data.frame(term=names(coef(fit)),estimate=coef(fit)),
          "next_coefficients.csv",row.names=FALSE)
q <- rep(NA_real_,nrow(d))
q[hold] <- predict(fit,newdata=X[hold,],type="response")
a0 <- q[hold]; y0 <- y[hold]; n1 <- sum(y0); n0 <- sum(1-y0)
stopifnot(all(is.finite(a0)), all(a0>=0 & a0<=1))
auc <- (sum(rank(a0,ties.method="average")[y0==1])-n1*(n1+1)/2)/(n1*n0)
# 基准是训练期整体命中率。Brier 为样本外预测概率与 0/1 的均方误差。
metrics <- data.frame(train_shots=sum(train),train_games=ids(d$GAME_ID[train]),
  test_shots=sum(hold),test_games=ids(d$GAME_ID[hold]),train_rate=mean(y[train]),
  test_rate=mean(y0),pred_mean=mean(a0),auc=auc,brier=mean((a0-y0)^2),
  constant_brier=mean((mean(y[train])-y0)^2))
write.csv(metrics,"next_metrics.csv",row.names=FALSE)
# 依预测概率排序等分为 10 组。相同预测值按原行序打破并列。
dec <- ceiling(10*rank(a0,ties.method="first")/length(a0))
cal <- aggregate(cbind(predicted=a0,actual=y0),list(decile=dec),mean)
cal$n <- tabulate(dec)
write.csv(cal,"next_calibration.csv",row.names=FALSE)

# 2. 三投窗口的第三投作为结果。即使有跨节窗口，也绝不跨球员或跨比赛。
j <- i[hold[i+2L]]+2L
prev <- y[j-1L]+y[j-2L]
# 只对同节的二、三投计算倒计时差。跨节不标记为快速再出手。
elapsed <- ifelse(d$PERIOD[j]==d$PERIOD[j-1L],d$key[j]-d$key[j-1L],Inf)
test <- data.frame(player=d$player_id[j],game=d$GAME_ID[j],prev=prev,
  hh=as.integer(prev==2L),gap=elapsed,actual=y[j],predicted=q[j],
  residual=y[j]-q[j],shot_ft=D[j],defender_ft=d$CLOSE_DEF_DIST[j],
  three=T3[j],at_rim=as.integer(D[j]<4))
stopifnot(length(j)==45931L,all(elapsed>=0),all(g[j]==g[j-2L]))
counts <- data.frame(total_windows=nrow(test),mixed=sum(prev==1L),
  HH=sum(prev==2L),MM=sum(prev==0L),raw_HH=mean(y[j][prev==2L]),
  raw_MM=mean(y[j][prev==0L]))
write.csv(counts,"next_counts.csv",row.names=FALSE)

# 3. 先在同一球员内比较，再用 n_HH*n_MM/(n_HH+n_MM) 加权。
# 等价于 z = 球员固定效应 + beta * HH + 误差。每组都必须有 HH 和 MM。
# 聚类稳健方差按球员、比赛两维加总，减去球员×比赛交叉组。CR0，无小样本乘数。
# 参考 Cameron, Gelbach & Miller (2011), doi:10.1198/jbes.2010.07136。
# 在训练所得模型固定的条件下报告正态近似区间，不包含第一阶段重新拟合的不确定性。
compare <- function(cutoff=-1L) {
  z <- test[test$prev!=1 & test$gap>cutoff,]
  frac <- ave(z$hh,z$player,FUN=mean)
  z <- z[frac>0 & frac<1,]
  pi <- ave(z$hh,z$player,FUN=mean)
  x <- z$hh-pi
  denom <- sum(x^2)
  cluster_sum <- function(s,by) sum(rowsum(s,by,reorder=FALSE)^2)
  pg <- interaction(z$player,z$game,drop=TRUE)
  vars <- c("actual","predicted","residual","shot_ft","defender_ft","three","at_rim")
  estimate <- function(v){
    u <- z[[v]]
    demeaned <- u-ave(u,z$player,FUN=mean)
    beta <- sum(x*demeaned)/denom
    e <- demeaned-x*beta
    scores <- x*e/denom
    variance <- cluster_sum(scores,z$player)+cluster_sum(scores,z$game)-cluster_sum(scores,pg)
    stopifnot(is.finite(variance),variance>0)
    se <- sqrt(variance)
    pos <- sum(u*pmax(x,0))/denom
    neg <- sum(u*pmax(-x,0))/denom
    stopifnot(abs(pos-neg-beta)<1e-9)
    data.frame(exclusion=if (cutoff<0) "all" else paste0("drop_le_",cutoff,"s"),
      outcome=v,n=nrow(z),HH=sum(z$hh),MM=sum(1-z$hh),
      players=ids(z$player),games=ids(z$game),mean_HH=pos,mean_MM=neg,
      beta=beta,se=se,lo=beta-1.96*se,hi=beta+1.96*se,p_two=2*pnorm(-abs(beta/se)))
  }
  ans <- do.call(rbind,lapply(vars,estimate))
  stopifnot(abs(ans$beta[1]-ans$beta[2]-ans$beta[3])<1e-10)
  ans
}
# 快速再出手可能包含补篮，不能据此确定篮板球。三个阈值都报告，不择优。
effects <- do.call(rbind,lapply(c(-1L,3L,5L,8L),compare))
write.csv(effects,"next_effects.csv",row.names=FALSE)
print(metrics)
print(counts)
print(effects[1:7,])
capture.output(metrics,counts,coef(fit),cal,effects,sessionInfo(),file="next_output.txt")

# 4. 样本外校准、固定效应的区间估计及预先列出的全部快速再出手检查。
navy <- "#10283F"; blue <- "#19618A"; orange <- "#B74213"
pdf("next_figures.pdf",width=8,height=4.4,family="Helvetica",useDingbats=FALSE)
par(mar=c(4,4.7,2.9,1.4),bty="n",las=1,mgp=c(2.5,.65,0))
plot(100*cal$predicted,100*cal$actual,type="n",xlim=c(20,85),ylim=c(20,85),
     xlab="Mean predicted field goal percentage",ylab="Observed field goal percentage",
     main="Calibration in 424 later games")
abline(0,1,col="grey60",lty=2)
lines(100*cal$predicted,100*cal$actual,type="b",pch=16,col=blue,lwd=2)
legend("topleft",legend=c("10 equal-size groups","Ideal calibration"),
       lty=1:2,col=c(blue,"grey60"),bty="n")
forest <- function(what,labels,title,cols) {
  m <- effects[what,]; at <- rev(seq_along(labels))
  par(mar=c(4.4,10,2.9,2))
  plot(100*m$beta,at,type="n",yaxt="n",xlim=c(-5,1),ylim=c(.45,length(at)+.55),
       main=title,xlab="HH minus MM (percentage points, 95% CI)",ylab="")
  abline(v=0,col="grey50",lty=2)
  axis(2,at,labels,tick=FALSE)
  segments(100*m$lo,at,100*m$hi,at,col=cols,lwd=2)
  points(100*m$beta,at,col=cols,pch=16,cex=1.35)
  text(100*m$beta,at+.25,sprintf("%+.2f",100*m$beta),col=cols)
}
forest(1:3,c("Observed","Predicted","Residual"),"Next shot after two makes vs. two misses",c(navy,blue,orange))
forest(which(effects$outcome=="residual"),c("All","Remove <= 3 s","Remove <= 5 s","Remove <= 8 s"),
       "Residual comparison after removing quick attempts",rep(orange,4))
dev.off()
