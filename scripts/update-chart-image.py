#!/usr/bin/env python3
"""Point the Helm chart at the newest semver tag of its container image."""

import argparse
import json
import os
import re
import sys
import urllib.request

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
VALUES = os.path.join(ROOT, "charts", "docker-azure-agent", "values.yaml")
CHART = os.path.join(ROOT, "charts", "docker-azure-agent", "Chart.yaml")
SEMVER = re.compile(r"^\d+\.\d+\.\d+$")


def emit(key, value):
    print(f"{key}={value}", file=sys.stderr)
    path = os.environ.get("GITHUB_OUTPUT")
    if path:
        with open(path, "a", encoding="utf-8") as handle:
            handle.write(f"{key}={value}\n")


def read(path):
    with open(path, encoding="utf-8") as handle:
        return handle.read()


def replace_once(path, pattern, replacement):
    text = read(path)
    updated, count = re.subn(pattern, replacement, text, count=1, flags=re.M)
    if count != 1:
        raise SystemExit(f"expected one match in {path} for {pattern}, found {count}")
    with open(path, "w", encoding="utf-8") as handle:
        handle.write(updated)


def image_repository():
    match = re.search(r"^  repository: (\S+)\s*$", read(VALUES), re.M)
    if not match:
        raise SystemExit(f"image.repository not found in {VALUES}")
    return match.group(1)


def image_tag():
    match = re.search(r'^  tag: "([^"]+)"\s*$', read(VALUES), re.M)
    if not match:
        raise SystemExit(f"image.tag not found in {VALUES}")
    return match.group(1)


def chart_version():
    match = re.search(r"^version: (\d+\.\d+\.\d+)\s*$", read(CHART), re.M)
    if not match:
        raise SystemExit(f"version not found in {CHART}")
    return match.group(1)


def bump_patch(version):
    major, minor, patch = version.split(".")
    return f"{major}.{minor}.{int(patch) + 1}"


def latest_semver(repository):
    url = f"https://hub.docker.com/v2/repositories/{repository}/tags?page_size=100"
    found = []
    while url:
        with urllib.request.urlopen(url, timeout=30) as response:
            payload = json.load(response)
        found.extend(
            tag["name"] for tag in payload.get("results", []) if SEMVER.fullmatch(tag["name"])
        )
        url = payload.get("next")
    if not found:
        raise SystemExit(f"no semver tags found for {repository}")
    return max(found, key=lambda tag: tuple(int(part) for part in tag.split(".")))


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--check", action="store_true", help="print the newest tag and do not edit files")
    args = parser.parse_args()

    repository = image_repository()
    current = image_tag()
    latest = latest_semver(repository)
    version = chart_version()
    print(f"{repository}: chart tag {current}, newest tag {latest}", file=sys.stderr)

    if latest == current:
        emit("changed", "false")
        emit("chart_version", version)
        emit("image_tag", current)
        emit("image_repository", repository)
        return

    version = bump_patch(version)
    if args.check:
        emit("changed", "true")
        emit("chart_version", version)
        emit("image_tag", latest)
        emit("image_repository", repository)
        return

    replace_once(VALUES, r'^  tag: "[^"]*"\s*$', f'  tag: "{latest}"')
    replace_once(CHART, r"^version: \d+\.\d+\.\d+\s*$", f"version: {version}")
    replace_once(CHART, r'^appVersion: "[^"]*"\s*$', f'appVersion: "{latest}"')
    emit("changed", "true")
    emit("chart_version", version)
    emit("image_tag", latest)
    emit("image_repository", repository)


if __name__ == "__main__":
    main()
