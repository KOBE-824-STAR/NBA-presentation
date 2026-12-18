# 补充分析｜2014-15 赛季部分逐次投篮记录。与 2024-25 年主样本独立处理，绝不拼接。
# tracking.R 与 next_shot.R 共用筛选与时间排序。只使用 R 自带包。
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
# 记录日期与 d 逐行对应，原始数据和清理后的数据互不混排。
kept_day <- day[!h0 %in% bad]
stopifnot(length(kept_day)==nrow(d))
