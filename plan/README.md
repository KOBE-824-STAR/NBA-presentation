# 重新生成 14 页中文研究方案

[第 5 版成品](../docs/research-plan.pdf)可直接阅读。方案使用 Python 排版，三个公式由 pdfLaTeX 绘制。课堂汇报和讲稿的 XeLaTeX 入口是仓库根目录的 [main.tex](../main.tex)。

## 在 macOS 上重建

在仓库根目录运行以下命令。需要 Python、带有 standalone、amsmath、newtx 和 xcolor 的 TeX Live，以及系统字体华文黑体、宋体、Avenir Next、Menlo 和 DIN Alternate。字体文件沿用 macOS 系统路径。

```sh
python3 -m venv build/venv
build/venv/bin/python -m pip install -r plan/requirements.txt
build/venv/bin/python plan/build.py
```

输出文件为 `build/research-plan.pdf`。中间文件写入系统临时目录，已发布的 PDF 会保留。

## 文件分工

- [build.py](build.py) 排版库里案例、统计推导、数据图表和汇报安排，添加书签、跳转链接、复选框及附件。
- [base-pages.pdf](base-pages.pdf) 是前五页复用的静态矢量底图，含固定正文、公式和全季检验结果。旧版案例已移除，正文和图形中的固定数字需要随样本变更单独核对。
- [cond_math.tex](cond_math.tex) 生成第 7、8 页的三个公式。构建脚本自动调用 pdfLaTeX。
- 构建会读取[库里插画](../assets/curry.png)、[常规赛参考结果](../analysis/reference/)和[追踪参考结果](../analysis/tracking/reference/)，并原样嵌入[第 5 版 R 复现包](../docs/NBA_Triples_v5.zip)。如更换数据，需同步更新参考结果、固定数字和附件。
- [readable.py](readable.py) 是放映稿和讲稿的可选后处理脚本。按[根目录说明](../README.md)生成 `main.pdf` 与 `notes.pdf` 后，在仓库根目录运行 `build/venv/bin/python plan/readable.py`，会生成带中文复制映射的 `main-CN.pdf` 与 `notes-CN.pdf`。
