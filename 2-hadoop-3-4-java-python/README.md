# 基于 Hadoop 与 Spark MLlib 的网络入侵检测大数据分析系统

本项目面向“大数据开发基础”期末项目，使用 NSL-KDD 网络入侵检测数据集，完成网络流量数据的存储、清洗、统计分析和入侵检测模型训练。

## 项目目标

- 使用 HDFS 存储网络流量数据。
- 使用 PySpark 读取和处理 NSL-KDD 数据。
- 分析正常流量与攻击流量的分布情况。
- 使用 Spark MLlib 训练入侵检测分类模型。
- 输出统计结果、模型评估结果和可视化图表。

## 技术栈

- Hadoop HDFS
- Apache Spark / PySpark
- Spark SQL
- Spark MLlib
- Python
- Matplotlib

## 目录结构

```text
.
├── data/
│   └── sample_nsl_kdd.csv
├── docs/
│   ├── 数据包分析.md
│   ├── 项目报告.md
│   └── hdfs_commands.md
├── output/
│   └── .gitkeep
├── sql/
│   └── hive_nsl_kdd.sql
├── src/
│   ├── 01_data_preview.py
│   ├── 02_data_analysis.py
│   ├── 03_train_model.py
│   ├── 04_visualization.py
│   └── schema.py
└── requirements.txt
```

## 数据集

推荐使用 NSL-KDD 数据集：

- 训练集：`KDDTrain+.txt`
- 测试集：`KDDTest+.txt`

如果暂时没有下载完整数据集，可以先使用 `data/sample_nsl_kdd.csv` 验证代码流程。

## 运行方式

本地小样例运行：

```bash
bash scripts/run_local_sample.sh
```

HDFS 运行示例：

```bash
hdfs dfs -mkdir -p /bigdata/nsl-kdd/input
hdfs dfs -put data/KDDTrain+.txt /bigdata/nsl-kdd/input/

spark-submit src/02_data_analysis.py \
  --input hdfs:///bigdata/nsl-kdd/input/KDDTrain+.txt \
  --output hdfs:///bigdata/nsl-kdd/output/analysis
```

Ubuntu 虚拟机推荐直接运行：

```bash
bash scripts/run_ubuntu.sh
```

## 核心功能

1. 数据预览：查看字段、样例数据、记录数量。
2. 数据分析：统计协议分布、服务分布、攻击类型分布、正常/攻击比例。
3. 入侵检测：将原始标签转换为二分类标签，使用决策树分类器训练模型。
4. 可视化：根据分析结果生成柱状图和饼图。

## 说明

为了降低课程项目实现难度，本项目采用二分类方案：

- `normal`：正常流量
- `attack`：攻击流量

后续可以扩展为多分类攻击识别，例如 DoS、Probe、R2L、U2R 等类型。
