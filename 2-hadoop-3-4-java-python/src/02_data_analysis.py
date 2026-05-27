import argparse

from pyspark.sql import SparkSession
from pyspark.sql import functions as F

from schema import read_nsl_kdd


def parse_args():
    parser = argparse.ArgumentParser(description="Analyze NSL-KDD network traffic data.")
    parser.add_argument("--input", required=True, help="Input NSL-KDD file path, local or HDFS.")
    parser.add_argument("--output", required=True, help="Output directory, local or HDFS.")
    return parser.parse_args()


def save_csv(df, path):
    df.coalesce(1).write.mode("overwrite").option("header", "true").csv(path)


def main():
    args = parse_args()
    spark = SparkSession.builder.appName("NSL-KDD Traffic Analysis").getOrCreate()

    df = read_nsl_kdd(spark, args.input).cache()

    label_summary = df.groupBy("binary_label").count().orderBy(F.desc("count"))
    protocol_summary = df.groupBy("protocol_type", "binary_label").count().orderBy("protocol_type", "binary_label")
    attack_top10 = (
        df.filter(F.col("label") != "normal")
        .groupBy("label")
        .count()
        .orderBy(F.desc("count"))
        .limit(10)
    )
    service_attack = (
        df.groupBy("service")
        .agg(
            F.count("*").alias("total_count"),
            F.sum(F.when(F.col("binary_label") == "attack", 1).otherwise(0)).alias("attack_count"),
        )
        .withColumn("attack_rate", F.round(F.col("attack_count") / F.col("total_count"), 4))
        .orderBy(F.desc("attack_count"))
        .limit(20)
    )
    byte_stats = df.groupBy("binary_label").agg(
        F.round(F.avg("src_bytes"), 2).alias("avg_src_bytes"),
        F.round(F.avg("dst_bytes"), 2).alias("avg_dst_bytes"),
        F.round(F.max("src_bytes"), 2).alias("max_src_bytes"),
        F.round(F.max("dst_bytes"), 2).alias("max_dst_bytes"),
    )

    label_summary.show()
    protocol_summary.show()
    attack_top10.show()
    service_attack.show()
    byte_stats.show()

    save_csv(label_summary, f"{args.output}/label_summary")
    save_csv(protocol_summary, f"{args.output}/protocol_summary")
    save_csv(attack_top10, f"{args.output}/attack_top10")
    save_csv(service_attack, f"{args.output}/service_attack")
    save_csv(byte_stats, f"{args.output}/byte_stats")

    spark.stop()


if __name__ == "__main__":
    main()
