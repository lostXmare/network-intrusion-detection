import argparse
from pathlib import Path

import matplotlib.pyplot as plt
import pandas as pd


def parse_args():
    parser = argparse.ArgumentParser(description="Generate charts from analysis CSV outputs.")
    parser.add_argument("--input", required=True, help="Local analysis output directory.")
    parser.add_argument("--output", required=True, help="Local chart output directory.")
    return parser.parse_args()


def read_spark_csv(folder):
    folder_path = Path(folder)
    csv_files = sorted(folder_path.glob("part-*.csv"))
    if not csv_files:
        raise FileNotFoundError(f"No Spark CSV part file found in {folder}")
    return pd.read_csv(csv_files[0])


def save_label_pie(df, output_dir):
    plt.figure(figsize=(6, 6))
    plt.pie(df["count"], labels=df["binary_label"], autopct="%1.1f%%", startangle=90)
    plt.title("Normal and Attack Traffic Ratio")
    plt.tight_layout()
    plt.savefig(str(output_dir / "label_summary.png"), dpi=160)
    plt.close()


def save_attack_bar(df, output_dir):
    plt.figure(figsize=(9, 5))
    plt.bar(df["label"], df["count"])
    plt.title("Top Attack Types")
    plt.xlabel("Attack Type")
    plt.ylabel("Count")
    plt.xticks(rotation=35, ha="right")
    plt.tight_layout()
    plt.savefig(str(output_dir / "attack_top10.png"), dpi=160)
    plt.close()


def save_protocol_bar(df, output_dir):
    pivot = df.pivot_table(index="protocol_type", columns="binary_label", values="count", fill_value=0)
    pivot.plot(kind="bar", figsize=(8, 5))
    plt.title("Protocol Traffic Distribution")
    plt.xlabel("Protocol")
    plt.ylabel("Count")
    plt.xticks(rotation=0)
    plt.tight_layout()
    plt.savefig(str(output_dir / "protocol_summary.png"), dpi=160)
    plt.close()


def main():
    args = parse_args()
    input_dir = Path(args.input)
    output_dir = Path(args.output)
    output_dir.mkdir(parents=True, exist_ok=True)

    label_summary = read_spark_csv(input_dir / "label_summary")
    attack_top10 = read_spark_csv(input_dir / "attack_top10")
    protocol_summary = read_spark_csv(input_dir / "protocol_summary")

    save_label_pie(label_summary, output_dir)
    save_attack_bar(attack_top10, output_dir)
    save_protocol_bar(protocol_summary, output_dir)

    print(f"Charts saved to {output_dir}")


if __name__ == "__main__":
    main()
