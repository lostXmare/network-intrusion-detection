import argparse

from pyspark.sql import SparkSession

from schema import read_nsl_kdd


def parse_args():
    parser = argparse.ArgumentParser(description="Preview NSL-KDD network traffic data.")
    parser.add_argument("--input", required=True, help="Input NSL-KDD file path, local or HDFS.")
    return parser.parse_args()


def main():
    args = parse_args()
    spark = SparkSession.builder.appName("NSL-KDD Data Preview").getOrCreate()

    df = read_nsl_kdd(spark, args.input)
    print("Total records:", df.count())
    print("Columns:", df.columns)

    df.select(
        "duration",
        "protocol_type",
        "service",
        "flag",
        "src_bytes",
        "dst_bytes",
        "label",
        "binary_label",
    ).show(20, truncate=False)

    df.groupBy("binary_label").count().show()
    spark.stop()


if __name__ == "__main__":
    main()
