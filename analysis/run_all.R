# 在解压后的 NBA_Triples 文件夹运行。两批数据分别计算，输出不写入 reference。
stopifnot(file.exists("shots.csv"),file.exists("nba.R"),file.exists("curry.R"),
          file.exists("tracking/tracking.R"),file.exists("tracking/track_input.csv"))
local({
  source("nba.R",local=new.env(parent=globalenv()),encoding="UTF-8")
  source("tracking/tracking.R",local=new.env(parent=globalenv()),encoding="UTF-8",chdir=TRUE)
  source("tracking/next_shot.R",local=new.env(parent=globalenv()),encoding="UTF-8",chdir=TRUE)
  fe <- read.csv("tracking/next_effects.csv")
  print(subset(fe, exclusion=="all"))
  stopifnot(nrow(fe)==28L, all(fe$n[fe$exclusion=="all"]==22829L))
  cs <- read.csv("curry_summary.csv")
  stopifnot(cs$observed==3L,cs$ge==52L,cs$total==120L,abs(cs$p_upper-13/30)<1e-12)
  print(cs)
  a <- read.csv("results.csv",row.names=1,check.names=FALSE)
  b <- read.csv("tracking/track_tests.csv",row.names=1,check.names=FALSE)
  print(a[,c("observed","expected","p_upper")])
  print(b[,c("observed","expected","p_upper")])
  stopifnot(a["main","observed"]==17853,b["defense","observed"]==9236,
            abs(b["defense","expected"]-9379.44888)<1e-4)
  message("Completed season, tracking and next-shot analyses. See results.csv, tracking/track_tests.csv and tracking/next_effects.csv.")
})
