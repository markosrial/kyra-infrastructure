#!/bin/sh

set -eu

echo "Waiting for Elasticsearch..."

until curl -s -u "${ELASTIC_USER}:${ELASTIC_PASSWORD}" \
    "${ELASTIC_HOST}" >/dev/null
do
    sleep 2
done

echo "Executing enrich policy..."

curl \
  --fail \
  -u "${ELASTIC_USER}:${ELASTIC_PASSWORD}" \
  -X POST \
  "${ELASTIC_HOST}/_enrich/policy/${CATALOG_ENRICH_POLICY}/_execute"

echo
echo "Enrich policy executed successfully."

echo "Starting reindex..."

curl \
  --fail \
  -u "${ELASTIC_USER}:${ELASTIC_PASSWORD}" \
  -H "Content-Type: application/json" \
  -X POST \
  "${ELASTIC_HOST}/_reindex" \
  -d "{
    \"source\": {
      \"index\": \"${SOURCE_INDEX}\"
    },
    \"dest\": {
      \"index\": \"${DEST_INDEX}\",
      \"pipeline\": \"${TRACKERS_INGEST_PIPELINE}\"
    }
}"

echo
echo "Reindex completed."