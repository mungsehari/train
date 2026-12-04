#!/usr/bin/env bash
# Downloads the train timetable data (about 97 MB) into backend/data/.
# Source: DataMeet Indian Railways data, CC0 license, collected around 2016.
# https://github.com/datameet/railways
set -euo pipefail

cd "$(dirname "$0")/../backend"
mkdir -p data

base="https://raw.githubusercontent.com/datameet/railways/master"
for file in trains.json schedules.json; do
  echo "Downloading $file ..."
  curl -fL --progress-bar -o "data/$file" "$base/$file"
done

echo "Done. Files are in backend/data/"
