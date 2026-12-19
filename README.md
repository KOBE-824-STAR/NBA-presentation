# NBA-presentation · NBA 球员的三连中比随机情况下更多吗？

An analysis of NBA games using shot-by-shot data.

第 5 版从斯蒂芬·库里的 10 投 7 中切入，用 2024–25 完整常规赛作置换主检验和马尔可夫条件检验，用 2014–15 赛季部分追踪记录分析两连中后下一投的出手选择。项目包含 11 页中文 Beamer 幻灯片与 11 页逐页讲稿。建议由一人汇报 8 分钟，另留 2 分钟答疑。

## 第 5 版材料

| 想做什么 | 直接打开 |
| --- | --- |
| 查看研究设计与推导 | [14 页研究方案](docs/research-plan.pdf) · [方案生成源码与说明](plan/) |
| 准备课堂展示 | [11 页放映稿](docs/slides.pdf) · [11 页逐页讲稿](docs/speaker-notes.pdf) · [18 秒无声演示](media/window_demo.mp4) |
| 修改演示材料 | [Beamer 主文件](main.tex) · [库里插画](assets/curry.png) · [视频生成脚本](media/window_demo.swift) |
| 查看数据 | [两份原表与来源](data/) · [常规赛 R 输入](analysis/shots.csv) · [历史追踪 R 输入](analysis/tracking/track_input.csv) |
| 查看结果 | [常规赛参考输出](analysis/reference/) · [追踪样本参考输出](analysis/tracking/reference/) |
| 运行分析 | [R 脚本与数据](analysis/) · [独立复现包 ZIP](docs/NBA_Triples_v5.zip) |

四份统计图集分别展示[全季置换](analysis/reference/figures.pdf)、[马尔可夫条件检验](analysis/reference/markov_figures.pdf)、[历史样本分层置换](analysis/tracking/reference/track_figures.pdf)和[下一投模型](analysis/tracking/reference/next_figures.pdf)。同目录还有 33 张 CSV 表和 4 份 R 文本输出，分属两批样本。

## 在南大 TeX 上编译

1. 登录[南大 TeX](https://tex.nju.edu.cn/)，在新建项目时选择从 GitHub 导入，选择 `KOBE-824-STAR/NBA-presentation` 的 `main` 分支。也可以[下载项目 ZIP](https://github.com/KOBE-824-STAR/NBA-presentation/archive/refs/heads/main.zip) 后上传。
2. 把主文件设为 `main.tex`，编译器选 **XeLaTeX**，点击编译。默认得到 16∶9 放映稿。
3. 在文件开头的 `\GroupNumber{}` 与 `\GroupMembers{}` 定义中填写组号和全体组员姓名。实际编辑的是 `\newcommand{\GroupNumber}{}` 与 `\newcommand{\GroupMembers}{}` 的最后一对花括号。提交前检查首页。
4. 如需单独导出讲稿，取消文件开头 `% \def\SpeakerCopy{1}` 的注释，编译并下载，再把该行注释掉。放映时请使用不含讲稿的 PDF。

同步前先确认两边没有未保存的修改。导入后若已关联 GitHub，可以在平台的同步菜单里获取仓库更新。ZIP 方式仅复制当前版本。

[南大 TeX 使用文档](https://doc.nju.edu.cn/books/latex) · [TeXPage 编译说明](https://www.texpage.com/docs/zh/learning-short/)

## 本地编译

使用带有 ctex、Beamer、PGFPlots、Fandol、Latin Modern 和 TeX Gyre 的 TeX Live。请保留仓库中的 `assets/curry.png`，编译时会在放映稿和讲稿的首页插入这张静态插画。无需联网、安装个人电脑字体或运行 R。

```sh
latexmk -xelatex -halt-on-error main.tex
xelatex -halt-on-error -jobname=notes '\def\SpeakerCopy{1}\input{main.tex}'
```

两条命令分别生成 `main.pdf` 和 `notes.pdf`。`latexmkrc` 默认使用 XeLaTeX。

## 8 分钟讲述安排

| 页 | 内容 | 时长 | 累计 |
|---|---|---:|---:|
| 1 | 从库里的 10 投 7 中引出问题 | 25 秒 | 00:25 |
| 2 | 在 8 个窗口里找到 3 个三连中，再说明全季样本 | 35 秒 | 01:00 |
| 3 | 按频数汇总 120 种排列，其中 52 种至少有 3 次三连中 | 40 秒 | 01:40 |
| 4 | 从单场期望 7/3 推到全季期望 18,263.68 次 | 45 秒 | 02:25 |
| 5 | 用 9,999 次重排回答上尾问题 | 55 秒 | 03:20 |
| 6 | 用对数刻度看清分布两端，区分原定上尾检验和事后双侧探索 | 45 秒 | 04:05 |
| 7 | 比较两连中和先失后中，库里的可比排列只剩 5 种 | 50 秒 | 04:55 |
| 8 | 估计下一投的命中优势比，解释条件似然和区间 | 65 秒 | 06:00 |
| 9 | 用历史样本估计出手难度，检验模型的预测 | 45 秒 | 06:45 |
| 10 | 同一球员内的实际差、预测差与剩余差，检查 5 秒筛选规则 | 50 秒 | 07:35 |
| 11 | 回到库里的例子，解释全季结论的边界 | 25 秒 | 08:00 |

库里的[静态头像](assets/curry.png)用内置 imagegen 生成，[提示词](assets/portrait-prompt.txt)随源码保留。可在第 2 页配合[独立的 18 秒无声演示](media/window_demo.mp4)讲解。前 9 秒标出三个窗口，其中两个重叠，后 9 秒枚举排列并累计频数。视频只有投篮标记、文字和统计图，PDF 可独立放映。[macOS 视频生成脚本](media/window_demo.swift)的使用方法见[复现说明](analysis/README.txt)。第 5 版沿用第 4 版的演示视频。

## 数据和图表

主样本的逐次出手记录来自 [Vladislav Shufinskiy 整理的 nba_data](https://github.com/shufinskiy/nba_data)，使用 [cdechoch 发布的 NBA Data Archive 镜像](https://huggingface.co/datasets/cdechoch/nba-data-archive/blob/main/per_season/shotdetail/2024.parquet)。示例取自 [2024 年 11 月 20 日老鹰客场对勇士](https://www.nba.com/game/0022400258/box-score)（当地时间）。库里（Stephen Curry，201939）的 10 次运动战出手依次为 `0 1 1 1 1 0 0 1 1 1`。第 2 至 4、3 至 5、8 至 10 投分别构成一个三连中窗口。两分球和三分球均计入，罚球不计入。原始常规赛数据覆盖 566 名球员，至少有一场出手达到 3 次的球员共 548 名。

给定 10 投 7 中，选择 3 次未中的位置，共有 120 种排列。产生 0 至 5 个三连中窗口的排列数依次为 4、24、40、36、12、4。精确上尾计入等号，合计 52 种（约 43.33%）。平均三连中次数为 280/120 = 7/3，约 2.33 次。课堂例子仅演示方法，全季检验汇总 21,659 个球员场次。

追踪样本取自 [chineseballer06 的 shot_logs_Height.csv](https://github.com/chineseballer06/NBA-Shot-Analysis/blob/36ddc1d4c7ff4019e53a10752fb852ec0adae5ca/shot_logs_Height.csv)，从 2014-10-28 到 2015-03-04，覆盖部分比赛。按出手编号排序，以比赛时钟核查先后。整组剔除编号不连续或缺首投的 92 个球员场次，以及时间倒退的另 20 个场次。剩下 126,767 投，描述命中率时保留短序列。在 13,014 个至少三投的球员场次内形成 98,824 个窗口。两批数据独立分析，不逐投拼接。

[原始数据](data/raw/)保留来源文件的全部列。[分析目录](analysis/)与第 5 版复现包提供相同的 R 脚本、分析用列和参考输出。两张输入表都保留原始记录的行序和行数。计数允许窗口重叠，在同一球员、同一场比赛内按节次、剩余时间递减和事件编号排序。表中数字及直方图使用固定分析结果，修改样本时需同步更新。

- 第 2 至 4 页取自 `audit.csv`、`example.csv`、`orders.csv`、`curry_distribution.csv`、`curry_summary.csv` 与 `checks.csv`。
- 第 5 页的柱高取自 `random.csv` 的 `main` 列。按宽度 20 次分箱，左开右闭，共 9,999 次。橙线标实测值，虚线标解析期望。
- 第 6 页取自 `tails.csv` 和 `tail_curve.csv`。用第 4 页的条件期望和连续命中段的组合计数作离散卷积。上尾包含 17,853 及以上，概率约 0.99994。事后按距均值的绝对偏差定义双侧，计入不超过 17,853 和不低于 18,675 的取值，概率约 0.000139。图示只截取部分范围，标记的是单个取值的概率质量，概率求和覆盖完整分布。
- 第 7 页取自 `markov_raw.csv`、`markov_curry.csv`。图中首末两投固定，每种相邻转移的次数固定。H 为命中，M 为未中。
- 第 8 页取自 `markov_results.csv`、`markov_likelihood.csv`。曲线表示相对似然，横线为检验反演得到的条件置信区间，二者的纵坐标没有对应关系。
- 第 9 页取自 `tracking/reference/next_metrics.csv` 和 `next_calibration.csv`。2014 年 479 场、67,942 投用于拟合模型。2015 年 1 月至 3 月 4 日的 424 场、58,825 投用于评价。两个时期没有重合的比赛。预测概率按从低到高分为十组，图中虚线代表组均值预测与实测相等。
- 第 10 页取自 `next_counts.csv` 和 `next_effects.csv`。图中点为同一球员内的加权差，横线为按球员和比赛双向聚类的近似 95% 置信区间。图中以百分点为单位，CSV 中概率差需乘 100。英尺无需换算。
- 第 11 页的每千窗口差为 (17,853 − 18,263.68) / 171,434 × 1,000，约 −2.40 次。偏少是看到结果后提出的探索性问题。历史追踪数据已分析过，不能作为该问题的全新确认样本。

## 2024–25 赛季的马尔可夫条件检验

这是看到三连中偏少后追加的探索。两连中后（HH）下一投共 17,853 / 38,268 命中，先失后中（MH）为 20,039 / 43,022。这两个比例没有按球员场次调整，窗口也重叠。不能按两组独立二项分布作简单的比例检验。

在每个球员场次内固定首末各两投、HH、HM、MH、MM 的转移次数。若该组内的下一投只与上一投有关且转移概率稳定，则所有满足条件的次序等可能。库里 10 投 7 中有 120 种次序，符合额外条件的 5 种中有 4 种出现 3 次三连中，另 1 种出现 4 次。新期望为 3.20。

在 m 次命中之间，将相邻命中记作 1，其余间隙为 0。长度 m−1 的标记中共有 b 个 1。相邻两个 1 对应一次三连中。首尾约束固定 a 个标记，其中有 f 个 1。分段计数得到超几何概率，各组分布用直接卷积合并。完整推导、退化情形和敏感性分析在 [markov.R](analysis/markov.R) 及复现包 README.txt。

假设同人同场内的基准对数优势和上一球的系数允许各组不同，仅对 HH 增加共同的额外对数优势 θ。条件化后，三连中总数为 t 的概率正比于零分布质量乘以 exp(θt)。以条件最大似然估计共同优势比 exp(θ)，并反演两端各 0.025 的含等号检验得到 95% 等尾区间。

21,659 组中有 8,145 组提供变化。条件期望为 18,024.51，实测 17,853。上尾概率为 0.99948，按距条件均值的绝对偏差定义的探索性双侧概率约为 0.00108。两连中相对先失后中的命中优势比为 0.939，95% 区间 [0.905, 0.975]。去掉同秒出手的球员场次后为 0.938，区间 [0.903, 0.974]。优势比描述模型中的关联，并未控制逐次出手难度或识别心理因素。区间未校正事后选择。

## 2014–15 历史样本的出手条件分析

此处更换了研究问题和对照组，比较 HH 与两连失（MM）之后的出手。不可把这些差值与前一节的优势比直接换算。

在训练期拟合分段线性逻辑回归。模型使用出手距离、防守距离、三分指示、三分与防守距离的交互、进攻剩余时间和防守者是否更高，未使用投手身份和此前的命中结果。16 个系数和全部折点见 [next_shot.R](analysis/tracking/next_shot.R)。留出期 AUC 为 0.638，Brier 分数为 0.2308，用训练期整体命中率预测每一投的分数为 0.2473。模型平均高估 1.25 个百分点。

在留出期 45,931 个三投窗口中，去掉前两次一中一失的 23,096 个窗口，再去掉只有一种状态的球员的 6 个窗口。剩下 279 名球员，9,431 次两连中和 13,398 次两连失。三投取自同人同场，允许同一人的不同窗口来自不同比赛。

若一名球员有 a 个两连中窗口和 b 个两连失窗口，他的权重为 ab / (a + b)。同一组权重下，实际命中率差为 −3.07 个百分点，模型预测差为 −2.03 个百分点，剩余差为 −1.04 个百分点，区间为 [−2.27, +0.19]。这是球员固定效应下的差值分解。区间假定拟合模型固定，方差按球员、比赛聚类后减去交叉项，未作小样本修正。结果为探索性关联，不能分离手感变化或证明因果关系。

保留旧版分组统计和置换检验供核查。投篮按两分的 0 至不足 4、4 至不足 10、至少 10 英尺及全部三分球分为四类，防守距离按 2、4、6 英尺划界。见 [tracking.R](analysis/tracking/tracking.R)，两个脚本共用 [prepare.R](analysis/tracking/prepare.R) 处理顺序和整组筛选。

## 用 R 复现

**只看库里案例**　把工作目录设为 `analysis`，运行 [curry.R](analysis/curry.R)。脚本从同目录的 `shots.csv` 中重新提取比赛、核对顺序并生成 `example.csv`，再输出全部排列、频数表和上尾概率。单独下载脚本时也可使用内置的十次命中标记。

```r
source("curry.R", encoding="UTF-8")
plot_curry()
```

**完整复现**　从仓库根目录运行下列命令。两张输入表已经就位，分析只使用 R 自带包。

```sh
cd analysis
Rscript run_all.R
```

在 RStudio 中，将工作目录设为 `analysis`，执行 `source("run_all.R", encoding="UTF-8")`。若使用[独立复现包](docs/NBA_Triples_v5.zip)，工作目录改为解压后的 `NBA_Triples`。新结果会写到脚本所在目录，可分别与 [reference](analysis/reference/) 和 [tracking/reference](analysis/tracking/reference/) 对照。原始数据的来源和字段变换见[数据说明](data/)。只编译 LaTeX 时无须运行 R。

**只运行马尔可夫条件检验**　在 `analysis` 目录运行 `source("markov.R", encoding="UTF-8")`。输出包括原始率、场次约束、库里五种排列、条件分布、效应量、相对似然和图形。

**只运行历史样本的下一投分析**　在 `analysis` 目录运行 `source("tracking/next_shot.R", chdir=TRUE, encoding="UTF-8")`。

## 答疑准备

**43.33% 说明什么？** 给定 10 投 7 中，随机排列产生至少 3 个三连中窗口的概率约为 43.33%。恰好 3 次的概率为 36/120，即 30%。这场球是选来演示的，不能用这个概率判断库里本人有没有热手。

**为什么不能直接用联盟命中率的三次方？** 球员和场次之间的命中率有差异。固定每组的实际命中数后，不放回抽样的概率也随每次命中改变。

**相邻窗口有共同出手，会影响检验吗？** 期望可以直接相加。计算随机波动时每次重排整条序列，再按原规则计数，保留了窗口之间的依赖。

**同秒投篮怎样处理？** 同秒按事件编号排序。剔除有同秒出手的球员场次后，170,029 个窗口实测 17,732 次，未分层期望 18,131.15 次，方向一致。

**为什么排除快速再出手？** 连续投丢后可能有短时间内的补篮，只有时间间隔无法确认球权。剔除第二投和第三投同节且相隔不超过 5 秒的窗口会去掉 5 个两连中和 474 个两连失窗口。此时剩余差变为 −1.34 个百分点，区间为 [−2.55, −0.13]。3 秒、5 秒和 8 秒都在复现包中报告。这些阈值使用同一组数据，无法视作独立验证。

**为什么不能说手感变差？** 投篮选择、战术和模型误差都会影响差值。筛选规则一变，区间是否跨零就会改变。全季检验关注的是全联盟总数，个人手感不能从这个汇总量直接读出。

## 方法参考

- [Besag & Mondal (2013)，马尔可夫链的精确条件检验](https://doi.org/10.1111/biom.12009)
- [Miller & Sanjurjo (2018)，连中选择偏差](https://doi.org/10.3982/ECTA14943)
- [Ritzwoller & Romano (2022)，随机性和连中检验](https://doi.org/10.1093/restud/rdab020)
- [Phipson & Smyth (2010)，蒙特卡罗置换检验的 p 值](https://doi.org/10.2202/1544-6115.1585)
- [Bocskocsky, Ezekowitz & Stein (2014)，出手难度与热手的研究背景](https://carolynstein.github.io/files/papers/hot_hand.pdf)
- [Cameron, Gelbach & Miller (2011)，多维聚类稳健推断](https://doi.org/10.1198/jbes.2010.07136)
