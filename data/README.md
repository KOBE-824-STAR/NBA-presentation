# 逐次投篮数据

两批样本分别分析。原表保存在 [raw](raw/)，R 直接读取 [analysis](../analysis/) 中的列子集。R 脚本负责排序、审核和筛选。输入表保留原表的全部行和行序。

| 范围 | 原始文件 | R 输入表 | 行数 | 原表列数 → 输入列数 |
| --- | --- | --- | ---: | ---: |
| 2024–25 完整常规赛 | [2024.parquet](raw/2024.parquet) | [shots.csv](../analysis/shots.csv) | 219,527 | 26 → 9 |
| 2014–15 部分比赛，2014-10-28 至 2015-03-04 | [shot_logs_Height.csv](raw/shot_logs_Height.csv) | [track_input.csv](../analysis/tracking/track_input.csv) | 128,069 | 23 → 15 |

## 来源与字段

- 常规赛数据由 [Vladislav Shufinskiy](https://github.com/shufinskiy/nba_data) 整理，取自 [cdechoch 的 NBA Data Archive 镜像](https://huggingface.co/datasets/cdechoch/nba-data-archive/blob/main/per_season/shotdetail/2024.parquet)。输入表缩短了列名，将 `SHOT_TYPE` 的两种投篮标签转换成 2、3。见[字段对应表](../analysis/README.txt)和[随附的 Apache 2.0 许可文本](../analysis/LICENSE.txt)。
- 追踪数据取自 [chineseballer06/NBA-Shot-Analysis 的 36ddc1d 版本](https://github.com/chineseballer06/NBA-Shot-Analysis/blob/36ddc1d4c7ff4019e53a10752fb852ec0adae5ca/shot_logs_Height.csv)。输入列按 [prepare.R](../analysis/tracking/prepare.R) 里的 `cols` 排列，保留原始数值。见[样本说明](../analysis/tracking/README.txt)和[上游授权文本](../analysis/tracking/SOURCE_LICENSE.md)。

## 核对原始文件

在仓库根目录运行 `shasum -a 256 -c data/SHA256SUMS`，可核对两份原表与第 5 版记录的 SHA-256。读取分析输入只需要 R，无需另装 Parquet 读取工具。
