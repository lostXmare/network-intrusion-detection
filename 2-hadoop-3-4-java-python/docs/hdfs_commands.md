# HDFS 常用命令

以下命令用于项目报告或课堂演示。

## 创建目录

```bash
hdfs dfs -mkdir -p /bigdata/nsl-kdd/input
hdfs dfs -mkdir -p /bigdata/nsl-kdd/output
```

## 上传数据集

```bash
hdfs dfs -put data/KDDTrain+.txt /bigdata/nsl-kdd/input/
hdfs dfs -put data/KDDTest+.txt /bigdata/nsl-kdd/input/
```

## 查看文件

```bash
hdfs dfs -ls /bigdata/nsl-kdd/input
hdfs dfs -head /bigdata/nsl-kdd/input/KDDTrain+.txt
```

## 运行 Spark 分析

```bash
spark-submit src/02_data_analysis.py \
  --input hdfs:///bigdata/nsl-kdd/input/KDDTrain+.txt \
  --output hdfs:///bigdata/nsl-kdd/output/analysis
```

## 运行 Spark MLlib 模型

```bash
spark-submit src/03_train_model.py \
  --input hdfs:///bigdata/nsl-kdd/input/KDDTrain+.txt \
  --output hdfs:///bigdata/nsl-kdd/output/model
```

## 查看输出结果

```bash
hdfs dfs -ls /bigdata/nsl-kdd/output/analysis
hdfs dfs -cat /bigdata/nsl-kdd/output/analysis/label_summary/part-*.csv
```
