# 补充分析｜2014-15 赛季部分逐次投篮记录。与 2024-25 年主样本独立处理，绝不拼接。
# 在 tracking 目录中运行 source("tracking.R", encoding="UTF-8")，仅用 R 自带包。
# 输入可选原始 CSV 或本包提供的字段节选 track_input.csv，两者排序和计算相同。
# 资料来源见同目录 README.txt，原 CSV 的 Git blob 为 027f0a4235baea38bbe95a844dae91761b112ea5。
cols <- c("GAME_ID","player_id","SHOT_NUMBER","PERIOD","GAME_CLOCK","MATCHUP",
          "PTS_TYPE","SHOT_DIST","CLOSE_DEF_DIST","SHOT_CLOCK","SHOOTER_height",
          "DEFENDER_height","FGM","SHOT_RESULT","TOUCH_TIME")
f <- "shot_logs_Height.csv"
if (file.exists(f)) {
  stopifnot(unname(tools::md5sum(f))=="7bf3087b94a5ab3a5aead2c50e46618f")
  a <- read.csv(f, stringsAsFactors=FALSE, check.names=FALSE)
  names(a)[1] <- "GAME_ID"  # 兼容 UTF-8 BOM
  a <- a[,cols]
} else {
  a <- read.csv("track_input.csv", stringsAsFactors=FALSE, check.names=FALSE)
}
stopifnot(identical(names(a),cols),nrow(a)==128069L,!anyNA(a),
          all(a$FGM %in% 0:1), all((a$SHOT_RESULT=="made")==a$FGM),
          all(a$PTS_TYPE %in% 2:3), all(a$SHOT_DIST>=0),all(a$CLOSE_DEF_DIST>=0),
          !anyDuplicated(a[c("GAME_ID","player_id","SHOT_NUMBER")]))
# ==== 1. 输入质量和排序。按球员场次整组剔除，绝不跨缺失投篮构造窗口。
a <- a[order(a$GAME_ID, a$player_id, a$SHOT_NUMBER), ]
gid <- function(x) cumsum(c(TRUE,diff(x$GAME_ID)!=0 | diff(x$player_id)!=0))
h0 <- gid(a)
day <- as.Date(sprintf("%s-%02d-%s",substr(a$MATCHUP,9,12),
              match(substr(a$MATCHUP,1,3),toupper(month.abb)),substr(a$MATCHUP,5,6)))
sec <- as.integer(sub(":.*","",a$GAME_CLOCK))*60L +
       as.integer(sub(".*:","",a$GAME_CLOCK))
stopifnot(!anyNA(day),!anyNA(sec),all(sec>=0 & sec<=ifelse(a$PERIOD>4,300,720)))
a$key <- 1000L*a$PERIOD - sec
# 组内出手编号应从 1 连续递增，按编号排列的时间不能倒退。
gap <- unique(h0[a$SHOT_NUMBER != sequence(tabulate(h0))])
back <- unique(h0[which(diff(h0)==0 & diff(a$key)<0)])
bad <- union(gap,back)
d <- a[!h0 %in% bad, ]
g <- gid(d)
ties <- unique(g[which(diff(g)==0 & diff(d$key)==0)])
n <- tabulate(g)
y <- d$FGM
m <- tabulate(g[y==1L],length(n))
i <- which(head(g,-2L)==tail(g,-2L))
count3 <- function(z, j=i) sum(z[j]*z[j+1L]*z[j+2L])
obs <- count3(y)
stopifnot(length(i)==sum(pmax(n-2L,0)), nrow(d)==126767L,length(i)==98824L,obs==9236L)
audit <- c(raw=nrow(a),raw_games=length(unique(a$GAME_ID)),raw_players=length(unique(a$player_id)),
  raw_groups=max(h0),raw_hits=sum(a$FGM),gap_groups=length(gap),reverse_groups=length(back),
  rejected=length(bad),dropped=sum(h0 %in% bad),negative_touch=sum(a$TOUCH_TIME<0),
  kept=nrow(d),games=length(unique(d$GAME_ID)),players=length(unique(d$player_id)),
  groups=length(n),eligible=sum(n>=3L),short=sum(n<3L),eligible_shots=sum(n[n>=3L]),
  eligible_players=length(unique(d$player_id[n[g]>=3])),tie_groups=length(ties),
  makes=sum(y),windows=length(i),triples=obs,clock_zero=sum(d$SHOT_CLOCK==0))
write.csv(data.frame(item=names(audit),value=audit),"track_audit.csv",row.names=FALSE)
print(range(day))
print(audit)
# ==== 2. 描述性比较用所有通过时间审核的出手，包含不足三投的组。
# 4 档出手类别，4 档最近防守人距离，单位英尺。边界统一左闭右开。
zone <- ifelse(d$PTS_TYPE==3L,4L,1L+(d$SHOT_DIST>=4)+(d$SHOT_DIST>=10))
def <- 1L + (d$CLOSE_DEF_DIST>=2)+(d$CLOSE_DEF_DIST>=4)+(d$CLOSE_DEF_DIST>=6)
# 身高数值口径有疑问，仅使用两方相对次序。进攻时间的 0 单列。
taller <- as.integer(d$DEFENDER_height>d$SHOOTER_height)
clock <- 1L+(d$SHOT_CLOCK>0)+(d$SHOT_CLOCK>4)
rates <- function(x,by) {
  b <- aggregate(cbind(attempts=rep(1L,length(x)),makes=x),by,sum)
  b$rate <- b$makes/b$attempts
  b[do.call(order,b[names(by)]), ]
}
grid <- rates(y,list(zone=zone,def=def))
overall <- rates(y,list(def=def))
# 用全体四类出手占比作共同权重。比较两组在同一种投篮构成下的命中率。
wt <- tabulate(zone)/length(y)
rate_mat <- matrix(grid$rate,nrow=4L,byrow=TRUE)
overall$std_rate <- as.vector(wt %*% rate_mat)
overall$three_share <- grid$attempts[grid$zone==4]/overall$attempts
height <- rates(y,list(zone=zone,taller=taller))
clocktab <- rates(y[zone==4],list(clock=clock[zone==4]))
for (f0 in c("grid","overall","height","clocktab"))
  write.csv(get(f0),paste0(f0,".csv"),row.names=FALSE)
print(grid);print(overall);print(height);print(clocktab)
# ==== 3. 三连中的期望。窗口跨层时仍按时间相邻的三个出手计数。
# 同一个层若在窗口内出现 a 次，需要连续抽中该层 a 个命中，即 (M)_a/(N)_a。

expected <- function(h) {
  N <- tabulate(h)
  M <- tabulate(h[y == 1L], length(N))
  a <- h[i]
  b <- h[i+1L]
  c <- h[i+2L]
  p <- function(s, k) pmax(M[s]-k, 0L) / (N[s]-k)
  p(a, 0L) * p(b, a == b) * p(c, (a == c) + (b == c))
}


hzone <- (g-1L)*4L+zone
hdef <- (hzone-1L)*4L+def
hheight <- (hdef-1L)*2L+1L+taller
hclock <- (hheight-1L)*3L+clock
blocks <- list(base=g,shot=hzone,defense=hdef,height=hheight,clock=hclock)
E <- lapply(blocks,expected)
keep <- !(g[i] %in% ties)
stats0 <- function(e,sel=rep(TRUE,length(i))) {
  x <- e[sel]
  ob <- count3(y,i[sel])
  c(windows=length(x),observed=ob,expected=sum(x),delta=ob-sum(x),
    per1000=1000*(ob-sum(x))/length(x),variable=sum(x>0 & x<1))
}
T0 <- t(sapply(E,stats0))
T1 <- t(sapply(E,stats0,sel=keep))
write.csv(T0,"benchmarks.csv")
write.csv(T1,"no_ties.csv")
print(T0); print(T1)
# ==== 4. 在球员场次内逐步细化，出手类别×防守距离是重点对照。身高和时钟仅供敏感性分析。
# 分层后不变的窗口不影响随机波动，可直接保留其贡献。全局 i 不变。

permute3 <- function(h, B, jwin, batch = 12L) {
  N <- tabulate(h)
  M <- tabulate(h[y == 1L], length(N))
  movable <- which(M > 0 & M < N)
  idx <- which(h %in% movable)
  idx <- idx[order(h[idx])]
  ends <- cumsum(N[movable])
  left <- M[movable]
  size <- N[movable]
  positions <- lapply(seq_len(max(size)), function(j) which(size >= j))
  base <- ends - size
  out <- numeric(B)
  for (s in seq.int(1L, B, by = batch)) {
    b <- min(batch, B-s+1L)
    remain <- matrix(left, length(left), b)
    z <- matrix(y, length(y), b)
    for (j in seq_along(positions)) {
      a <- positions[[j]]
      draw <- runif(length(a)*b) * (size[a]-j+1L) < remain[a,,drop=FALSE]
      z[idx[base[a]+j], ] <- draw
      remain[a, ] <- remain[a,,drop=FALSE] - draw
    }
    if (s == 1L) {
      stopifnot(all(remain == 0L),
                all(tabulate(h[z[,1] == 1L], length(N)) == M))
    }
    out[s:(s+b-1L)] <- colSums(z[jwin,,drop=FALSE] * z[jwin+1L,,drop=FALSE] *
                               z[jwin+2L,,drop=FALSE])
  }
  out
}


RNGkind("Mersenne-Twister","Inversion","Rejection")
B <- 9999L
trial <- function(h,e,seed) {
  set.seed(seed)
  j <- i[e>0 & e<1]
  out <- permute3(h,B,j) + sum(e==1)
  stopifnot(abs(mean(out)-sum(e))<6*sd(out)/sqrt(B))
  out
}
baseline <- trial(g,E$base,20261215)
defense <- trial(hdef,E$defense,20261216)
shot <- trial(hzone,E$shot,20261217)
height_adj <- trial(hheight,E$height,20261218)
clock_adj <- trial(hclock,E$clock,20261219)
write.csv(data.frame(baseline,shot,defense,height_adj,clock_adj),"track_random.csv",row.names=FALSE)
summ <- function(x,e) {
  ge <- sum(x>=obs)
  c(observed=obs,expected=sum(e),sim_mean=mean(x),sd=sd(x),
    quantile(x,c(.025,.975),type=1),ge=ge,B=length(x),p_upper=(1+ge)/(1+length(x)))
}
test <- rbind(base=summ(baseline,E$base),shot=summ(shot,E$shot),
              defense=summ(defense,E$defense),height=summ(height_adj,E$height),
              clock=summ(clock_adj,E$clock))
write.csv(test,"track_tests.csv")
print(test)


# ==== 5. 输出图表和附录用核对值。
pdf("track_figures.pdf",width=8,height=4.5,family="Helvetica",useDingbats=FALSE)
par(mar=c(4.3,4.2,2.5,1.3),las=1,bty="n",mgp=c(2.4,.7,0))
axisdef <- c("<2","2 to <4","4 to <6","6+")
v <- rbind(overall$rate,rate_mat[4,],overall$std_rate)
matplot(1:4,100*t(v),type="b",lty=c(2,1,1),pch=c(1,16,17),lwd=2,xaxt="n",
        col=c("#52667B","#B84312","#19618A"),ylim=c(15,70),
        xlab="Distance to nearest defender (ft)",ylab="Field goals (%)",
        main="Same shots, different comparisons")
axis(1,1:4,axisdef)
legend("topleft",c("All shots","3-pointers","Standardized"),bty="n",ncol=3,
       col=c("#52667B","#B84312","#19618A"),lty=c(2,1,1),pch=c(1,16,17))
matplot(1:4,100*t(rate_mat),type="b",col=c("#176782","#B84312","#55667A","#13724F"),
        pch=15:18,lty=1,xaxt="n",ylim=c(15,100),xlab="Distance to nearest defender (ft)",
        ylab="Field goals (%)",main="Breakdown by shot type and shot distance")
axis(1,1:4,axisdef)
legend("topleft",c("2PT <4","2PT 4 to <10","2PT 10+","3PT"),bty="n",ncol=2,
       col=c("#176782","#B84312","#55667A","#13724F"),pch=15:18,lty=1)
for (nm in c("base","defense")) {
  x <- if (nm=="base") baseline else defense
  hist(x,breaks=seq(10*floor(min(x)/10)-10,10*ceiling(max(x)/10)+10,10),border="white",col="#19618A",
       xlim=range(c(obs,x))+c(-20,20),main=paste("2014-15 tracking sample:",nm),
       xlab="Three-make windows",ylab="Permutations")
  abline(v=obs,col="#B84312",lwd=2)
  abline(v=sum(E[[nm]]),col="#10283F",lwd=2,lty=2)
}
dev.off()
capture.output(range(day),audit,grid,overall,height,clocktab,T0,T1,test,
               sessionInfo(),file="track_output.txt")
