
"""Create a Taskcat project containing only the workload template under test."""

import argparse
import json
import os
from pathlib import Path
from shutil import copyfile


def prepare(destination: Path) -> None:
    region = os.environ["AWS_REGION"]
    key_name = os.environ["LAB_KEY_NAME"]
    admin_ssh = os.environ["LAB_ADMIN_SSH"]
    bucket = os.environ["LAB_TASKCAT_BUCKET"]
    build_number = os.environ.get("CODEBUILD_BUILD_NUMBER", "local")
    config = {
        "project": {
            "name": f"nt548-lab2-{build_number}",
            "regions": [region],
            "package_lambda": False,
        },
        "tests": {
            "network": {
                "template": "./template.yaml",
                "s3_bucket": bucket,
                "parameters": {
                    "ProjectName": "nt548-lab2-taskcat",
                    "AdminSSHLocation": admin_ssh,
                    "KeyName": key_name,
                },
            },
        },
    }
    destination.mkdir(parents=True, exist_ok=True)
    copyfile(Path(__file__).with_name("template.yaml"), destination / "template.yaml")
    # JSON is valid YAML and escapes environment values without shell interpolation.
    (destination / ".taskcat.yml").write_text(json.dumps(config, indent=2), encoding="utf-8")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("destination", type=Path)
    prepare(parser.parse_args().destination)
