# NBA 球员的三连中比随机情况下更多吗？

2024–25 赛季 NBA 常规赛的条件置换检验。项目包含 8 页中文 Beamer 幻灯片和 8 页逐页讲稿。建议由一人汇报 8 分钟，另留 2 分钟答疑。

## 在南大 TeX 上编译

1. 登录[南大 TeX](https://tex.nju.edu.cn/)，在新建项目时选择从 GitHub 导入，选择 `KOBE-824-STAR/nba-three-in-a-row` 的 `main` 分支。如果账号无法访问私有仓库，也可以上传项目源码 ZIP。
2. 把主文件设为 `main.tex`，编译器选 **XeLaTeX**，点击编译。默认得到 16∶9 放映稿。
3. 在文件开头的 `\GroupNumber{}` 与 `\GroupMembers{}` 定义中填写组号和全体组员姓名。实际编辑的是 `\newcommand{\GroupNumber}{}` 与 `\newcommand{\GroupMembers}{}` 的最后一对花括号。提交前检查首页。
4. 如需单独导出讲稿，取消文件开头 `% \def\SpeakerCopy{1}` 的注释，编译并下载，再把该行注释掉。放映时请使用不含讲稿的 PDF。

同步前先确认两边没有未保存的修改。导入后若已关联 GitHub，可以在平台的同步菜单里获取仓库更新。ZIP 方式仅复制当前版本。

[南大 TeX 使用文档](https://doc.nju.edu.cn/books/latex) · [TeXPage 编译说明](https://www.texpage.com/docs/zh/learning-short/)

## 本地编译

使用带有 ctex、Beamer、PGFPlots、Fandol、Latin Modern 和 TeX Gyre 的 TeX Live。项目不依赖外部图片、个人电脑字体或 R 环境。

```sh
latexmk -xelatex -halt-on-error main.tex
xelatex -halt-on-error -jobname=notes '\def\SpeakerCopy{1}\input{main.tex}'
```

两条命令分别生成 `main.pdf` 和 `notes.pdf`。`latexmkrc` 默认使用 XeLaTeX。

## 8 分钟讲述安排

| 页 | 内容 | 时长 | 累计 |
|---|---|---:|---:|
| 1 | 从拉松的四连中提出问题 | 35 秒 | 00:35 |
| 2 | 定义重叠窗口并说明样本 | 50 秒 | 01:25 |
| 3 | 枚举 6 投 4 中的 15 种排列 | 65 秒 | 02:30 |
| 4 | 推导单组期望和全季期望 | 65 秒 | 03:35 |
| 5 | 用 9,999 次重排回答上尾问题 | 90 秒 | 05:05 |
| 6 | 按投篮类型和距离分层 | 70 秒 | 06:15 |
| 7 | 区分原定上尾检验和事后双侧探索 | 60 秒 | 07:15 |
| 8 | 回答问题、界定结论并提出复核办法 | 45 秒 | 08:00 |

## 数据和图表

逐次出手记录来自 [Vladislav Shufinskiy 整理的 nba_data](https://github.com/shufinskiy/nba_data)，使用 [cdechoch 发布的 NBA Data Archive 镜像](https://huggingface.co/datasets/cdechoch/nba-data-archive/blob/main/per_season/shotdetail/2024.parquet)。示例为 [2024 年 11 月 4 日国王对热火](https://www.nba.com/game/0022400159/box-score)一役中 Pelle Larsson 的 6 次运动战投篮，按顺序为 0、1、1、1、1、0。

统计结果来自配套 R 复现包。仓库只保存演示源码和编译说明，原始数据及 R 脚本另存。计数允许窗口重叠，在同一球员、同一场比赛内按节次、剩余时间递减和事件编号排序。表中数字及直方图使用固定分析结果，修改样本时需同步更新。

- 第 2 至 4 页取自 `audit.csv`、`example.csv`、`orders.csv` 与 `checks.csv`。
- 第 5 页的柱高取自 `random.csv` 的 `main` 列。按宽度 20 次分箱，左开右闭，共 9,999 次。橙线标实测值，虚线标解析期望。
- 第 6 页取自 `zones.csv` 和 `results.csv`。分类命中率使用全部出手，检验样本限定为至少出手 3 次的球员场次。
- 第 7 页的概率取自 `exact.csv`，用组合分布数值卷积求得。双侧结果按绝对偏差计算，属于事后探索。
- 第 8 页以 171,434 个窗口作分母，报告每千窗口的次数差。不能据此推断某一名球员的心理状态。

## 答疑准备

**为什么不能直接用联盟命中率的三次方？** 球员和场次之间的命中率有差异。固定每组的实际命中数后，不放回抽样的概率也随每次命中改变。

**相邻窗口有共同出手，会影响检验吗？** 期望可以直接相加。计算随机波动时每次重排整条序列，再按原规则计数，保留了窗口之间的依赖。

**同秒投篮怎样处理？** 同秒按事件编号排序。剔除有同秒出手的球员场次后，170,029 个窗口实测 17,732 次，未分层期望 18,131.15 次，方向一致。

## 方法参考

- [Miller & Sanjurjo (2018)，连中选择偏差](https://doi.org/10.3982/ECTA14943)
- [Ritzwoller & Romano (2022)，随机性和连中检验](https://doi.org/10.1093/restud/rdab020)
- [Phipson & Smyth (2010)，蒙特卡罗置换检验的 p 值](https://doi.org/10.2202/1544-6115.1585)
