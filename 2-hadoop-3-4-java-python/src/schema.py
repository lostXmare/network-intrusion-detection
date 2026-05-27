from pyspark.sql import functions as F
from pyspark.sql.types import DoubleType, IntegerType, StringType, StructField, StructType


COLUMNS = [
    "duration",
    "protocol_type",
    "service",
    "flag",
    "src_bytes",
    "dst_bytes",
    "land",
    "wrong_fragment",
    "urgent",
    "hot",
    "num_failed_logins",
    "logged_in",
    "num_compromised",
    "root_shell",
    "su_attempted",
    "num_root",
    "num_file_creations",
    "num_shells",
    "num_access_files",
    "num_outbound_cmds",
    "is_host_login",
    "is_guest_login",
    "count",
    "srv_count",
    "serror_rate",
    "srv_serror_rate",
    "rerror_rate",
    "srv_rerror_rate",
    "same_srv_rate",
    "diff_srv_rate",
    "srv_diff_host_rate",
    "dst_host_count",
    "dst_host_srv_count",
    "dst_host_same_srv_rate",
    "dst_host_diff_srv_rate",
    "dst_host_same_src_port_rate",
    "dst_host_srv_diff_host_rate",
    "dst_host_serror_rate",
    "dst_host_srv_serror_rate",
    "dst_host_rerror_rate",
    "dst_host_srv_rerror_rate",
    "label",
    "difficulty",
]

CATEGORICAL_COLUMNS = ["protocol_type", "service", "flag"]

NUMERIC_COLUMNS = [name for name in COLUMNS if name not in CATEGORICAL_COLUMNS + ["label"]]


def nsl_kdd_schema() -> StructType:
    fields = []
    for name in COLUMNS:
        if name in CATEGORICAL_COLUMNS or name == "label":
            fields.append(StructField(name, StringType(), True))
        elif name in ["duration", "src_bytes", "dst_bytes", "difficulty"]:
            fields.append(StructField(name, IntegerType(), True))
        else:
            fields.append(StructField(name, DoubleType(), True))
    return StructType(fields)


def read_nsl_kdd(spark, input_path):
    return (
        spark.read.option("header", "false")
        .option("mode", "DROPMALFORMED")
        .schema(nsl_kdd_schema())
        .csv(input_path)
        .withColumn("label", F.regexp_replace(F.col("label"), r"\.$", ""))
        .withColumn("binary_label", F.when(F.col("label") == "normal", "normal").otherwise("attack"))
    )
