NBA 三连中研究方案第 5 版　追踪样本

数据来源
chineseballer06 / NBA-Shot-Analysis，shot_logs_Height.csv
https://github.com/chineseballer06/NBA-Shot-Analysis/blob/36ddc1d4c7ff4019e53a10752fb852ec0adae5ca/shot_logs_Height.csv
Git blob 027f0a4235baea38bbe95a844dae91761b112ea5
原始 CSV 的 SHA-256 为 59413a828974e8e203baf8b18840919823fa584eec4486598875f59f9a1ec661
原项目的说明与授权文字另存于 SOURCE_LICENSE.md。此目录只为课程研究复核保留所用字段。
本目录不适用上层 2024–25 数据的许可说明。分析和图表由所附代码计算。

如何运行
解压后在 tracking 目录内，下一投分析运行 source("next_shot.R",encoding="UTF-8")，分层置换运行 source("tracking.R",encoding="UTF-8")。
如在 NBA_Triples 主目录，使用 source("tracking/tracking.R",chdir=TRUE,encoding="UTF-8")。
默认读取 track_input.csv。也可以把上面链接的原始 shot_logs_Height.csv 放在本目录，代码会核对原文件 MD5 并优先选择原始文件。
track_input.csv 是从 23 列原表筛出的 15 列，保持原始行序及所有 128,069 行。所取列名按 prepare.R 开头 cols 的顺序排列。不改动数值，统一 CSV 格式和换行符。
结果文件写到脚本同目录。reference 内保留本次运行输出。只使用 R 自带包，测试环境为 WebR 0.6.1 中的 R 4.6.0。

研究口径
MATCHUP 的前 12 位给出日期，范围从 2014-10-28 到 2015-03-04，仅覆盖部分赛季。
GAME_ID 与 player_id 定义球员场次。按 SHOT_NUMBER 排列，用 PERIOD 和 GAME_CLOCK 核查时间，FGM 与 SHOT_RESULT 核对命中。
删除整组编号缺失或时间倒退的记录。相同秒保留编号顺序，另算剔除所有同秒组后的期望。
PTS_TYPE 与 SHOT_DIST 给出四类投篮。两分球距离为 [0,4)、[4,10)、[10,+∞) 英尺，三分球单列。该分类记为 zone 1 至 4。
CLOSE_DEF_DIST 为最近防守距离，分为 [0,2)、[2,4)、[4,6)、[6,+∞) 英尺。该分类记为 def 1 至 4。
DEFENDER_height > SHOOTER_height 时 taller=1，其他为 0。原仓库把身高标成英尺，但原始数值为 69 至 86，本分析不据此换算实际身高。
SHOT_CLOCK 的分组依次为 0、(0,4]、(4,24] 秒。零秒单列，未验证是否包含填补值。TOUCH_TIME 仅用于核查异常，不进入分层。
描述性命中率以 126,767 条通过排序审核的出手为分母。置换检验使用其中 13,014 个至少三投的球员场次，有 98,824 个窗口。
基准、投篮类别、防守距离、相对身高和进攻时钟模型逐层增加限制。每行模拟 9,999 次，各行依次使用种子 20261215、20261217、20261216、20261218、20261219。均按上尾计数并加一校正。
五种基准共享同一批窗口，最后两项为探索性敏感性分析，不代表独立重复实验。

输出索引
track_audit.csv     样本及排序排查
grid.csv            四类投篮与四档防守距离的 16 格交叉表
overall.csv         全部投篮的粗率、采用统一四类出手权重的标准化率、三分出手占比
height.csv          防守者是否更高，按投篮类别列出命中率
clocktab.csv        三分出手按进攻计时分组
benchmarks.csv      实测、理论期望、每千差与可能变动的窗口数
no_ties.csv         去掉同秒并列球员场次后重复计算的理论期望
track_tests.csv     逐行置换结果，含 2.5% 和 97.5% 经验分位数、模拟上尾概率
track_random.csv    每列一套随机重排总数
track_figures.pdf   粗率与标准化率、分投篮类别命中率、未分层及防守分层的分布图
track_output.txt    核心结果和 R 版本信息

下一投分析
历史样本的对照是 MM（两连失）。上一层目录 markov.R 的比较在 2024–25 赛季，对照为 MH（先失后中），两个样本和效应量各自报告。
训练期至 2014 年 12 月 31 日。479 场、67,942 投。2015 年 1 月 1 日至 3 月 4 日留出 424 场、58,825 投。
先按日期拆分，再用 glm 拟合二项逻辑回归。含截距共 16 个系数，训练时未使用投手身份和此前命中标记。
投篮距离 D 的折点为 4、10、23、27 英尺。最近防守距离 F 截至 10 英尺，折点为 2、4、6 英尺。
加三分指示及其与 F 的乘积、进攻时间及其 4 秒折点、零秒标记、最近防守人是否更高。
在留出期用 AUC、Brier 分数和十分组校准检查表现。该模型未完全校准，预测均值比实测高 1.25 个百分点。
留出期的 45,931 个连续三投窗口中，排除前两投一中一失的 23,096 个，再排除缺少可比状态球员的 6 个。
同一球员前两投全中记为 HH，全失为 MM。窗口不跨比赛。允许同一球员的 HH 与 MM 来自不同比赛。
按球员固定效应估计 HH 减 MM。两组均值对各球员赋相同权重 a*b/(a+b)，其中 a、b 为该球员的 HH 与 MM 次数。
只保留两种情况都出现过的球员。基准 279 名球员，9,431 个 HH 和 13,398 个 MM，合计 22,829 个窗口。
actual 为命中标记，predicted 为模型预测概率，residual 为两者之差。三项系数满足实际差 = 预测差 + 剩余差。
shot_ft、defender_ft 以英尺计。其余变量乘 100 转为百分点，含三分占比 three 和不足 4 英尺出手占比 at_rim。
方差按球员和比赛双向聚类，减去球员场次交叉贡献，CR0。区间用正态近似，假定预测模型固定，不计重新拟合的误差。
drop_le_3s、drop_le_5s、drop_le_8s 分别剔除第二投与第三投在同一节且间隔不超过指定秒数的整个窗口。
每次先筛选窗口再重算权重。5 秒规则剔除 5 个 HH 和 474 个 MM。跨节保留，原始投篮不重接，补篮身份未经确认。
全部阈值属于事后探索，未作多重比较校正。估计结果只能描述相关性，无法直接测量手感或证明因果关系。

下一投输出索引
next_coefficients.csv    含截距的 16 个回归系数
next_metrics.csv         时间切分、预测和实际均值、AUC、Brier 分数及常数基准
next_calibration.csv     按预测排序等分成十组的预测均值、实际命中率与出手数，同分依时间整理后的行序排列
next_counts.csv          按前两球结果计数及未经球员调整的两组粗率，尚未排除 6 个不可比窗口
next_effects.csv         各情形 7 项比较的同人加权均值、差值、双向聚类标准误、近似 95% 区间及双侧 p 值
next_figures.pdf         校准图、实际差与预测差及剩余差、再出手时间阈值下的剩余差
next_output.txt          关键输出和 R 会话信息

研究背景与方法
Bocskocsky, A., Ezekowitz, J. & Stein, C. (2014). Heat Check: New Evidence on the Hot Hand in Basketball.
https://carolynstein.github.io/files/papers/hot_hand.pdf
Cameron, A. C., Gelbach, J. B. & Miller, D. L. (2011). Robust Inference With Multiway Clustering.
Journal of Business & Economic Statistics, 29(2), 238-249.
https://doi.org/10.1198/jbes.2010.07136
两篇文章分别提供研究背景和聚类方差方法。项目全部样本结果由所附脚本计算。
