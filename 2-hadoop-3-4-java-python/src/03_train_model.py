import argparse

from pyspark.ml import Pipeline
from pyspark.ml.classification import DecisionTreeClassifier
from pyspark.ml.evaluation import BinaryClassificationEvaluator, MulticlassClassificationEvaluator
from pyspark.ml.feature import StringIndexer, VectorAssembler
from pyspark.sql import SparkSession

from schema import CATEGORICAL_COLUMNS, NUMERIC_COLUMNS, read_nsl_kdd


def parse_args():
    parser = argparse.ArgumentParser(description="Train a Spark MLlib intrusion detection model.")
    parser.add_argument("--input", required=True, help="Input NSL-KDD file path, local or HDFS.")
    parser.add_argument("--output", required=True, help="Output directory, local or HDFS.")
    return parser.parse_args()


def main():
    args = parse_args()
    spark = SparkSession.builder.appName("NSL-KDD Intrusion Detection Model").getOrCreate()

    df = read_nsl_kdd(spark, args.input).na.fill(0)

    label_indexer = StringIndexer(inputCol="binary_label", outputCol="label_index", handleInvalid="keep")
    category_indexers = [
        StringIndexer(inputCol=col, outputCol=f"{col}_index", handleInvalid="keep")
        for col in CATEGORICAL_COLUMNS
    ]
    feature_columns = NUMERIC_COLUMNS + [f"{col}_index" for col in CATEGORICAL_COLUMNS]
    assembler = VectorAssembler(inputCols=feature_columns, outputCol="features")
    classifier = DecisionTreeClassifier(
        labelCol="label_index",
        featuresCol="features",
        maxDepth=5,
        maxBins=128,
        seed=42,
    )

    pipeline = Pipeline(stages=[label_indexer] + category_indexers + [assembler, classifier])
    if df.count() < 30:
        train_df = df
        test_df = df
    else:
        train_df, test_df = df.randomSplit([0.8, 0.2], seed=42)

    model = pipeline.fit(train_df)
    predictions = model.transform(test_df)

    accuracy_eval = MulticlassClassificationEvaluator(
        labelCol="label_index", predictionCol="prediction", metricName="accuracy"
    )
    f1_eval = MulticlassClassificationEvaluator(
        labelCol="label_index", predictionCol="prediction", metricName="f1"
    )
    auc_eval = BinaryClassificationEvaluator(
        labelCol="label_index", rawPredictionCol="rawPrediction", metricName="areaUnderROC"
    )

    accuracy = accuracy_eval.evaluate(predictions)
    f1_score = f1_eval.evaluate(predictions)
    auc = auc_eval.evaluate(predictions)

    print(f"Accuracy: {accuracy:.4f}")
    print(f"F1 Score: {f1_score:.4f}")
    print(f"Area Under ROC: {auc:.4f}")

    metrics = spark.createDataFrame(
        [
            ("accuracy", float(accuracy)),
            ("f1_score", float(f1_score)),
            ("area_under_roc", float(auc)),
        ],
        ["metric", "value"],
    )
    confusion_matrix = predictions.groupBy("label_index", "prediction").count().orderBy("label_index", "prediction")

    confusion_matrix.show()
    metrics.coalesce(1).write.mode("overwrite").option("header", "true").csv(f"{args.output}/metrics")
    confusion_matrix.coalesce(1).write.mode("overwrite").option("header", "true").csv(
        f"{args.output}/confusion_matrix"
    )

    predictions.select(
        "protocol_type",
        "service",
        "flag",
        "src_bytes",
        "dst_bytes",
        "binary_label",
        "label_index",
        "prediction",
    ).coalesce(1).write.mode("overwrite").option("header", "true").csv(f"{args.output}/predictions")

    model.write().overwrite().save(f"{args.output}/decision_tree_model")
    spark.stop()


if __name__ == "__main__":
    main()
