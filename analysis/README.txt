NBA 三连中研究方案　第 5 版　2026 年 12 月 18 日

在 R 或 RStudio 中将工作目录设为解压后的 NBA_Triples，运行下列任意一条命令即可。
库里原始排列例子    source("curry.R", encoding="UTF-8")
运行两批完整分析  source("run_all.R", encoding="UTF-8")
只做马尔可夫检验  source("markov.R", encoding="UTF-8")
只做下一投分析    source("tracking/next_shot.R", chdir=TRUE, encoding="UTF-8")
复核原分层置换    source("tracking/tracking.R", chdir=TRUE, encoding="UTF-8")

库里案例
当地时间 2024-11-20，金州勇士主场对亚特兰大老鹰。比赛编号 0022400258，球员 Stephen Curry，编号 201939。
全场运动战 10 投 7 中。第 2 至 4、3 至 5、8 至 10 投构成三个三连中窗口，允许跨节，排除罚球。
在 120 种等可能的命中排列中，0 至 5 个三连中窗口分别有 4、24、40、36、12、4 种排列。
期望为 280/120 = 7/3，约 2.33 次。上尾共 36 + 12 + 4 = 52 种，52/120 约为 43.33%。
这是固定 10 投 7 中后至少出现 3 次三连中的条件概率。它不能直接衡量“热手”的概率。
本例用于展示算法。全季统计量仍汇总所有符合条件的球员场次，两批样本分别检验。

在本包中，curry.R 会读取 shots.csv，核对这 10 投的原始记录。若单独下载此脚本且没有 shots.csv，
它会提示并使用脚本内的已核实序列，只生成枚举表和汇总，跳过逐投导出。执行 plot_curry() 可重画两幅案例图。
完整分析运行后，主样本和追踪样本各自的 reference 文件夹保留本次输出，便于对比。
追踪数据的来源、筛选规则、列名和授权说明见 tracking/README.txt 与 tracking/SOURCE_LICENSE.md。

NBA 球员的三连中比随机情况下更多吗？
2024-25 常规赛  ｜  研究方案配套材料  ｜  2026-12-18

一、复现
将压缩包完整解压。脚本 nba.R、curry.R 与 shots.csv 放在同一路径。
在 R 或 RStudio 中将工作目录设为该文件夹，运行下面两行。
stopifnot(file.exists("shots.csv"), file.exists("nba.R"), file.exists("curry.R"))
source("nba.R", encoding = "UTF-8")

仅用 R 自带包，无需联网。完整运行会在工作目录中写出同名结果文件。
reference 文件夹保留本次运行结果，供比对。若从方案 PDF 提取附件，
请将整个 ZIP 解压后再运行脚本。output.txt 为本次汇总。
建议在全新 R 会话中运行。实测使用 WebR 0.6.1 中的 R 4.6.0。
同一随机数算法、种子、分批数及输入顺序下可重复本次模拟。
不同 R 版本最后几位浮点误差可能略有差别。

二、数据来源与转换记录
原始整理者为 Vladislav Shufinskiy，源项目为 nba_data。
https://github.com/shufinskiy/nba_data
本次下载使用 cdechoch 发布的 NBA Data Archive（Parquet 镜像）。
https://huggingface.co/datasets/cdechoch/nba-data-archive
https://huggingface.co/datasets/cdechoch/nba-data-archive/resolve/main/per_season/shotdetail/2024.parquet
源文件的 SHA-256
8907cb39199ffe70ae9b46ecdfb37c232ed5dd98a5ad5b45caad603241aa33b1
数据按 Apache License 2.0 发布，随附 LICENSE.txt。未采用 NBA 商标图样。
本文件包的修改说明如下。将常规赛文件转换为 CSV，原序保留全部 219,527 条记录，
选取以下 9 个字段并缩短列名。投篮类型从英文标签转换为整数 2、3。
ID 按整数存储，NBA 比赛网站通常将比赛号左补零到 10 位。R 程序会重新排序。

game       GAME_ID                  比赛编号
player     PLAYER_ID                球员编号
event      GAME_EVENT_ID            场内事件编号
period     PERIOD                   节次，含加时
min        MINUTES_REMAINING        本节剩余分钟
sec        SECONDS_REMAINING        本节剩余秒数
pts        SHOT_TYPE                投篮分值类别，未命中时也标 2 或 3
ft         SHOT_DISTANCE            出手距离，英尺
hit        SHOT_MADE_FLAG           命中为 1，未中为 0

三、核对结果与文件
audit.csv       样本核查、短序列及同秒出手。24,835 个球员场次，21,659 个有窗口。
example.csv     2024-11-20 库里对老鹰的 10 次出手，shot 表示个人出手序号。
orders.csv      10 投 7 中的 120 种排列。前 10 列为逐次投篮结果，最后一列为三连中次数。
curry_summary.csv        单场出手、命中、窗口、实测、期望、上尾排列数、排列总数与条件上尾概率。
curry_distribution.csv   0 至 5 个窗口各自的排列数和概率，标明是否达到或超过实测值。
zones.csv       四类投篮的出手数、命中数与命中率。
main.csv        主检验的 9,999 次置换总数。
random.csv      每列为一种检验的 9,999 次重排结果，两列独立模拟。
results.csv     实测、理论期望、实测减期望、每千窗口差、模拟均值和标准差、
                中间 95% 参考范围、达到或超过实测的次数、重复次数、上尾模拟 p 值。
checks.csv      理论标准差、同秒整组排除、分层期望和有变动可能的窗口数。
exact.csv       主检验的组合计数与离散卷积结果，含后续探索的绝对偏差双侧概率。
tails.csv       上尾含等号，双侧据离均值的绝对距离累加。左端至多 17,853，右端至少 18,675。
tail_curve.csv  17,700 到 18,830 的绘图数据，概率使用全分布计算。side 只标记双侧探索。
figures.pdf     主检验、分层检验、分组命中率、库里逐投图、120 种排列的频数图和全季对数概率图。
output.txt      主要输出及 R 版本信息。

四、研究口径
同一名球员同一场内的连续三次个人运动战出手全中，计一个窗口。允许重叠。
不含罚球，跨节保留，绝不跨场。主检验按各球员场次固定命中数和出手数。
右尾检验问三连中是否偏多，显著性水平 5%。主检验和分层检验各置换 9,999 次。
模拟使用 20261213 和 20261214 两个种子。模拟上尾 p 值都为 1.0000，
更细的主分析组合概率约为 0.999936。它表示随机重排达到或超过实测总数的概率。
主结果为 17,853 个窗口，理论期望 18,263.68 个。结果反而偏低。
分层比较保留每组每类出手和命中总数，各次出手所属的类别与位置不变。
两分球分为 0 至 3 英尺、4 至 9 英尺、10 英尺及以上三层，三分球单独一层。
原始样本覆盖 566 名球员，至少有一场出手达到 3 次的球员共 548 名。
分层期望为 18,252.62 个。距离不能完整度量难度，不对个体心理作因果解释。
双侧结果是看到数据后追加的探索性分析，若继续研究，宜在另一赛季预先固定方案再验证。

五、研究线索与方法文献
官方比赛技术统计
https://www.nba.com/game/0022400258/box-score
Miller, J. B. & Sanjurjo, A. (2018). Surprised by the Hot Hand Fallacy?
A Truth in the Law of Small Numbers. Econometrica, 86(6), 2019-2047.
https://doi.org/10.3982/ECTA14943
Ritzwoller, D. M. & Romano, J. P. (2022). Uncertainty in the Hot Hand Fallacy:
Detecting Streaky Alternatives to Random Bernoulli Sequences.
The Review of Economic Studies, 89(2), 976-1007.
https://doi.org/10.1093/restud/rdab020
Phipson, B. & Smyth, G. K. (2010). Permutation P-values should never be zero:
Calculating exact P-values when permutations are randomly drawn.
Statistical Applications in Genetics and Molecular Biology, 9, Article 39.
https://doi.org/10.2202/1544-6115.1585

文献用于说明方法背景。本方案的窗口统计量与实测数字由所附脚本计算。

六、马尔可夫条件检验和效应量
问题仍用 2024–25 常规赛。H 为命中，M 为未中。在上一球命中的情况下比较两连中 HH 和先失后中 MH。
原检验只固定每名球员每一场的出手与命中总数。新问题为看过总数偏少之后的探索，不改变原主检验。
同人同场固定首两投、末两投和 HH、HM、MH、MM 四种转移次数。条件化后每种历史后仍有下一投的次数固定。
若在每个球员场次内，转移概率恒定，且下一投只取决于上一投，则满足约束的序列有相同概率。假设各场次组独立。
原始汇总为 HH 后 17,853 / 38,268 与 MH 后 20,039 / 43,022。相邻窗口依赖，分组组成也不同，不直接比较两组粗率作推断。

每场 m 次命中之间有 m−1 个间隙。相邻命中标 1，存在未中标 0。标记中 b 个 1，等于 HH 总数。
固定首末两投和转移表后，给定任何满足限制的标记串，补入未命中投篮的方案数都相同。
原因是内部有相同个数的非空失手段，外侧的未中段受首、末两投约束，未中总数也相同。
首投为 H 时第一个标记必须等于第二投结果。末投为 H 时最后一个标记必须等于倒数第二投结果。
用 a 记固定的标记数，f 记固定为 1 的标记数。记 Z=m−1−b，间隙串中有 h 段连续的 1，三连中次数为 t=b−h。
一般情形下，b 个 1 分成 h 个非空段有 C(b−1,h−1) 种分法。Z 个 0 形成 Z+1 个可放入整段 1 的槽位。
固定 a 个端点后还需挑出 h−f 个槽位。乘积 C(b−1,t) C(m−b−a,b−f−t) 除以 C(m−1−a,b−f) 就是 t 的条件概率。
故使用超几何分布 dhyper(t,b−1,m−b−a,b−f)。没有 1、没有 0、总数唯一的情形用常数，不对 0 除法求期望。
各组分布以直接卷积合并。全季 21,659 组中有 8,145 组可变，另外 13,514 组固定贡献 4,842 次。条件期望 18,024.51 次。
库里的 120 种排列中，5 种满足条件。m=7，b=5，a=1，f=1。四种为 3 次，一种为 4 次，期望 3.20。

效应模型自个人第 3 投起，logit P(命中)=组截距+组系数×上一投命中+θ×前两投全中。前两项允许各组不同。
给定上述条件，转移总数和 HH 机会数都固定，消去各组的前两项。令 R=exp(θ)，表示 HH 对 MH 的共同命中优势比。
条件质量 P_R(T=t) 与 P_0(T=t) R^t 成正比。解 E_R(T)=Tobs 得条件最大似然估计。
区间下限解 P_R(T≥Tobs)=0.025，上限解 P_R(T≤Tobs)=0.025。两端都含实测值。使用完整离散分布，未作正态近似。
另报的双侧 p 以对条件均值的绝对偏差定义，与区间反演的等尾规则不同。以上结果为观察性、事后探索，未作多重比较校正。
R 为 0.939，95% 等尾区间 [0.905, 0.975]。优势相对低约 6.1%，并非命中率低 6.1 个百分点。没有控制逐次出手难度。
作为敏感性分析，另排除存在同秒记录的完整球员场次，R 为 0.938，区间 [0.903, 0.974]。此处无随机种子。

markov_raw.csv          两组的下一投机会数、命中、未中和未调整的命中率
markov_groups.csv       逐球员场次的相邻命中、机会、约束、实测、可变范围、期望、方差、同秒标记
markov_curry.csv        库里符合额外条件的所有排列。读取时将 sequence 作为字符串保留开头的 0
markov_results.csv      两种筛选下的条件均值、标准差、尾概率、优势比和等尾区间
markov_curve.csv        零分布均值附近 6 个标准差的绘图区间，每个整数的概率
markov_likelihood.csv   0.87 至 1.04 的相对似然，用于绘图。推断使用全部数值分布
markov_figures.pdf      全季一阶条件分布、相对似然与区间
markov_output.txt       关键数值、排列和 R 版本
方法背景见 Besag, J. & Mondal, D. (2013). Exact Goodness-of-Fit Tests for Markov Chains.
https://doi.org/10.1111/biom.12009
间隙计数、条件选择和本项目的计算见 markov.R。

七、历史样本的下一投分析
追踪数据按 2015-01-01 分为较早和较晚的比赛。tracking/prepare.R 供两套历史数据分析共用。
tracking/next_shot.R 估计分段线性逻辑回归，在留出期验证并比较同一名球员两连中和两连失后的下一投。
请从 tracking/README.txt 查阅筛选、同人比较、双向聚类区间、敏感性分析和 next_ 文件说明。
追踪数据已在之前的方案中做过描述性分析。模型按时间留出，仅供探索，不视为未查看过的验证赛季。

八、可选的课堂演示
独立的 18 秒无声 MP4 可在第 2 页边讲边播，演示连续窗口与 120 种排列。静态 PDF 不依赖视频。
media/window_demo.swift 是 macOS 动画源码，只读两份结果表，不需要任何人物素材。
在装有 Swift 命令行工具的 Mac 上，在 NBA_Triples 目录运行以下两行。输出文件名应尚未占用。
swiftc -O media/window_demo.swift -o animate
./animate reference/example.csv reference/orders.csv windows.mp4
无须运行 Swift 即可复现全部统计分析。
