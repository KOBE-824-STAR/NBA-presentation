# NBA 2024-25 常规赛 ｜ 将工作目录设为 shots.csv 所在文件夹。使用基础 R。
# 真实记录取自 NBA Data Archive，来源、字段对应及修改说明见 README.txt。
# 研究目标是检验真实三连中窗口是否多于随机顺序，方向固定为上尾。
# ==== 1. 校验输入，在同人同场内按照节次、剩余时间和事件号排序
d <- read.csv("shots.csv", colClasses = "integer")
stopifnot(nrow(d) == 219527L, !anyNA(d), all(d$hit %in% 0:1),
          all(d$pts %in% 2:3), all(d$ft >= 0),
          !anyDuplicated(d[c("game", "event")]))
d$time <- 1000L*d$period - 60L*d$min - d$sec
d <- d[order(d$game, d$player, d$time, d$event), ]
g <- cumsum(c(TRUE, diff(d$game) != 0 | diff(d$player) != 0))
y <- d$hit
n <- tabulate(g)
m <- tabulate(g[y == 1L], length(n))
same <- which(diff(g) == 0 & diff(d$time) == 0)
ties <- unique(g[same])
o <- order(g, d$event)
reversals <- sum(diff(g[o]) == 0 & diff(d$time[o]) < 0)
# Windows may overlap. All three shots must be in the same player-game.
i <- which(head(g, -2L) == tail(g, -2L))
count3 <- function(z, j = i) sum(z[j] * z[j+1L] * z[j+2L])
obs <- count3(y)
stopifnot(length(i) == sum(pmax(n-2L, 0L)))
band <- ifelse(d$pts == 3L, 4L, 1L + (d$ft >= 4L) + (d$ft >= 10L))
strata <- 4L*(g-1L) + band
zones <- data.frame(zone = c("2PT 0-3", "2PT 4-9", "2PT 10+", "3PT"),
                    attempts = tabulate(band), makes = tabulate(band[y == 1L]))
zones$rate <- zones$makes / zones$attempts
write.csv(zones, "zones.csv", row.names = FALSE)
# 开场实例。与单独运行使用同一份代码，按时间核实库里的真实出手。
source("curry.R", local=TRUE, encoding="UTF-8")
ex <- subset(d, game==22400258L & player==201939L)
stopifnot(identical(ex$hit,curry$hit),
          count3(ex$hit,seq_len(nrow(ex)-2L))==curry$summary$observed)
audit <- c(shots = length(y), makes = sum(y), games = length(unique(d$game)),
  players = length(unique(d$player)), groups = length(n), short = sum(n < 3),
  eligible = sum(n >= 3), eligible_shots = sum(n[n >= 3]),
  eligible_players = length(unique(d$player[n[g] >= 3])),
  windows = length(i), triples = obs, reversals = reversals,
  same_second = length(same), tied_groups = length(ties))
write.csv(data.frame(item = names(audit), value = audit),
          "audit.csv", row.names = FALSE)
# ==== 2. 利用不放回抽样计算理论期望和主模型的方差
# h is the ID of the exchangeability block, not the window boundary.
expected <- function(h) {
  N <- tabulate(h)
  M <- tabulate(h[y == 1L], length(N))
  a <- h[i]
  b <- h[i+1L]
  c <- h[i+2L]
  p <- function(s, k) pmax(M[s]-k, 0L) / (N[s]-k)
  p(a, 0L) * p(b, a == b) * p(c, (a == c) + (b == c))
}
e1 <- expected(g)
e2 <- expected(strata)
eligible <- which(n >= 3)
N <- n[eligible]
M <- m[eligible]
stopifnot(abs(sum(e1) - sum(M*(M-1)*(M-2)/(N*(N-1)))) < 1e-6)
# Variance under the main null, allowing windows to share shots.
w <- N - 2
pall <- function(k) choose(M, k) / pmax(1, choose(N, k))
v1 <- w*pall(3) + 2*pmax(w-1, 0)*pall(4) + 2*pmax(w-2, 0)*pall(5)
v1 <- v1 + pmax(w-2, 0)*pmax(w-3, 0)*pall(6) - (w*pall(3))^2
# Exclude whole player-games with tied clock readings, never single shots.
keep <- !(g[i] %in% ties)
audit2 <- c(exact = sum(e1), exact_sd = sqrt(sum(v1)), adjusted = sum(e2),
  no_tie_groups = length(unique(g[i[keep]])), no_tie_windows = sum(keep),
  no_tie_obs = count3(y, i[keep]), no_tie_mean = sum(e1[keep]),
  no_tie_adj = sum(e2[keep]), variable1 = sum(e1>0 & e1<1),
  variable2 = sum(e2>0 & e2<1))
write.csv(data.frame(item = names(audit2), value = audit2),
          "checks.csv", row.names = FALSE)
# ==== 3. 组内置换。同一列为一次完整的模拟，逐个位置无放回地分配命中。
# In each block, P(next = 1) = makes left / shots left.
# Skip constant blocks. A batch of independent shuffles shares only indices.
permute3 <- function(h, B, batch = 12L) {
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
    out[s:(s+b-1L)] <- colSums(z[i,,drop=FALSE] * z[i+1L,,drop=FALSE] *
                               z[i+2L,,drop=FALSE])
  }
  out
}
RNGkind("Mersenne-Twister", "Inversion", "Rejection")
B <- 9999L
set.seed(20261213)
main <- permute3(g, B)
write.csv(data.frame(main), "main.csv", row.names = FALSE)
# ==== 4. 距离分层对照。投篮类别的顺序保持不变，同类结果只在本组内交换。
set.seed(20261214)
adjusted <- permute3(strata, B)
write.csv(data.frame(main, adjusted), "random.csv", row.names = FALSE)
summarize <- function(x, e) {
  ge <- sum(x >= obs)
  c(observed = obs, expected = sum(e), delta = obs-sum(e),
    per1000 = 1000*(obs-sum(e))/length(i), sim_mean = mean(x), sd = sd(x),
    quantile(x, c(.025, .975), type = 1), ge = ge, B = length(x),
    p_upper = (ge+1)/(length(x)+1))
}
res <- rbind(main = summarize(main, e1), adjusted = summarize(adjusted, e2))
write.csv(res, "results.csv")
print(audit)
print(zones)
print(audit2)
print(res)
# ==== 5. 用连续命中段的组合计数和概率卷积独立核对主检验
# A sequence with m makes has r made runs, k of them with length >= 2.
# Its triple count is m-r-k. Choose the r gaps, then the k longer runs,
# then distribute the m-r extra hits in positive parts among those k runs.
runlaw <- function(n, m) {
  if (m < 3L) return(1)
  q <- numeric(m-1L)
  for (r in seq_len(min(n-m+1L, m))) {
    k <- if (m == r) 0L else seq_len(min(r, m-r))
    ways <- if (m == r) 1 else choose(r,k)*choose(m-r-1,k-1)
    t <- m-r-k
    q[t+1] <- q[t+1] + choose(n-m+1,r)*ways/choose(n,m)
  }
  stopifnot(abs(sum(q)-1) < 1e-10)
  q
}
# 用库里一场的全枚举结果交叉验证按命中段数计算的概率分布。
stopifnot(max(abs(runlaw(10L,7L)-curry$dist$probability)) < 1e-12)
# Independent block counts add, so multiply probability polynomials.
times <- as.data.frame(table(n, m), stringsAsFactors = FALSE)
times <- subset(times, Freq > 0 & as.integer(m) >= 3)
L <- 2^ceiling(log2(1+sum(pmax(m-2,0))))
G <- rep(1+0i,L)
for (a in seq_len(nrow(times))) {
  q <- runlaw(as.integer(times$n[a]),as.integer(times$m[a]))
  G <- G * fft(c(q, numeric(L-length(q))))^times$Freq[a]
}
p <- Re(fft(G, inverse=TRUE))/L
stopifnot(min(p) > -1e-10, abs(sum(p)-1) < 1e-8)
p[abs(p) < 1e-13] <- 0
p <- p / sum(p)
t <- seq_along(p)-1L
mu <- sum(e1)
ref <- c(mean = sum(t*p), sd = sqrt(sum((t-mu)^2*p)),
         lo = min(t[cumsum(p) >= .025]), hi = min(t[cumsum(p) >= .975]),
         p_upper = sum(p[t >= obs]),
         p_two_exploratory = sum(p[abs(t-mu) >= abs(obs-mu)]))
stopifnot(abs(ref[1]-mu) < 1e-5, abs(ref[2]-sqrt(sum(v1))) < 1e-4)
write.csv(data.frame(item=names(ref),value=ref),"exact.csv",row.names=FALSE)
print(ref)
# 5b. 保留原定上尾问题。双侧探索按与均值的绝对距离定义，离散分布在两端不对称。
# 实测落在均值左侧。左侧包含实测，右侧从对称位置向上取整。
right_cut <- ceiling(2*mu-obs)
tails <- data.frame(observed=obs,expected=mu,sd=unname(ref["sd"]),
   z_obs=(obs-mu)/unname(ref["sd"]),right_cut=right_cut,
   below=sum(p[t<obs]),at_obs=sum(p[t==obs]),upper=sum(p[t>=obs]),
   left_inclusive=sum(p[t<=obs]),right_inclusive=sum(p[t>=right_cut]),
   two_exploratory=unname(ref["p_two_exploratory"]))
stopifnot(obs<mu,right_cut==18675L,
          abs(tails$below+tails$upper-1)<1e-9,
          abs(tails$left_inclusive+tails$right_inclusive-tails$two_exploratory)<1e-10)
write.csv(tails,"tails.csv",row.names=FALSE)
# 只导出画图的横坐标范围。所有概率仍基于完整分布计算。
use <- t>=17700L & t<=18830L
curve <- data.frame(total=t[use],mass=p[use],
                    side=ifelse(t[use]<=obs,"left",ifelse(t[use]>=right_cut,"right","center")))
write.csv(curve,"tail_curve.csv",row.names=FALSE)
print(tails)
# ==== 6. 生成图表和汇总文件，英文图注便于跨平台重现。
blue <- "#176782"
orange <- "#BD471F"
ink <- "#162D42"
pdf("figures.pdf", width=7.5, height=3.30, family="Helvetica",
    useDingbats=FALSE, pointsize=11)
par(mar=c(3.5,4,1.7,1), mgp=c(2.1,.6,0), tcl=-.25, las=1,
    col.axis=ink,col.lab=ink,col.main=ink,bty="n")
draw <- function(x, e, title) {
  br <- seq(floor((min(obs,x)-50)/20)*20,ceiling((max(x)+50)/20)*20,20)
  h <- hist(x,breaks=br,plot=FALSE)
  plot(h,main=title,xlab="Three-hit windows",ylab="Permutations",
       col=blue,border="white",ylim=c(0, 1.15*max(h$counts)))
  abline(v=obs,col=orange,lwd=2)
  abline(v=sum(e),col=ink,lty=2,lwd=1.7)
  legend("topleft",legend=c(paste("Observed",obs),
    sprintf("Expected %.1f",sum(e))),lty=1:2,lwd=2,
    col=c(orange,ink),bty="o",box.col="white",bg="white",cex=.90)
}
draw(main,e1,"Within player and game")
draw(adjusted,e2,"Within player, game and shot category")
at <- barplot(100*zones$rate,names.arg=zones$zone,ylim=c(0,80),
              main="Accuracy by shot category",col=blue,border=NA,
              ylab="Field goal percentage")
text(at,100*zones$rate+4,sprintf("%.1f%%",100*zones$rate),col=ink)
plot_curry(curry)
# 对数纵轴能显示极小的概率质量。两端的概率由原始质量加总。
par(mar=c(3.5,5.7,1.7,1))
plot(curve$total,curve$mass,log="y",type="l",col=blue,lwd=2,xaxt="n",
     ylim=c(1e-9,1e-2),main="Conditional distribution of the season total",
     xlab="Three-hit windows",ylab="")
mtext("Mass (log scale)", side=2, line=4.25, las=0, col=ink)
axis(1,at=c(17700,obs,18050,round(mu),18470,right_cut,18830))
for (side0 in c("left","right")) {
  cut <- curve[curve$side==side0,]
  lines(cut$total,cut$mass,col=orange,lwd=2.7)
}
abline(v=c(obs,right_cut),lty=2,col=orange)
abline(v=mu,lty=3,col=ink)
text(obs-16,0.0005,"Left",col=orange,pos=2)
text(right_cut+16,0.0005,"Right",col=orange,pos=4)
dev.off()
capture.output(audit, zones, audit2, res, ref, tails, ex, curry$summary, curry$dist,
               sessionInfo(),file="output.txt")
