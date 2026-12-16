#!/usr/bin/env bash
# Generate one image through the OmniRoute gateway and write it to a PNG file.
# Usage: generate.sh "<prompt>" <output.png>
# Tries each model in OMNIROUTE_IMAGE_MODELS in order and stops at the first success.
set -u

readonly DEFAULT_MODELS="codex/gpt-image-2.5-flare,antigravity/gemini-3.1-flash-image"
readonly REQUEST_TIMEOUT_SECONDS=170

if [ $# -ne 2 ]; then
  echo "usage: generate.sh \"<prompt>\" <output.png>" >&2
  exit 2
fi
prompt=$1
output_path=$2

# Claude Code already exports the gateway under the ANTHROPIC_* names.
base_url=${OMNIROUTE_BASE_URL:-${ANTHROPIC_BASE_URL:-}}
auth_token=${OMNIROUTE_AUTH_TOKEN:-${ANTHROPIC_AUTH_TOKEN:-}}
if [ -z "$base_url" ] || [ -z "$auth_token" ]; then
  echo "error: set OMNIROUTE_BASE_URL and OMNIROUTE_AUTH_TOKEN (the base URL already ends in /v1)" >&2
  exit 2
fi
for required_tool in curl jq base64; do
  command -v "$required_tool" >/dev/null || { echo "error: $required_tool is required" >&2; exit 2; }
done

request_body_file=$(mktemp)
response_file=$(mktemp)
trap 'rm -f "$request_body_file" "$response_file"' EXIT

IFS=',' read -r -a models <<<"${OMNIROUTE_IMAGE_MODELS:-$DEFAULT_MODELS}"
for model in "${models[@]}"; do
  jq -n --arg model "$model" --arg prompt "$prompt" '{model: $model, prompt: $prompt, n: 1}' >"$request_body_file"
  http_status=$(curl -s -m "$REQUEST_TIMEOUT_SECONDS" -o "$response_file" -w '%{http_code}' \
    "$base_url/images/generations" \
    -H "Authorization: Bearer $auth_token" -H 'content-type: application/json' \
    --data @"$request_body_file")

  if [ "$http_status" = "200" ] && jq -e '.data[0].b64_json' "$response_file" >/dev/null 2>&1; then
    jq -r '.data[0].b64_json' "$response_file" | base64 -d >"$output_path"
    echo "ok: $model -> $output_path"
    exit 0
  fi
  reason=$(jq -r '.error.message // "no image in response"' "$response_file" 2>/dev/null | cut -c1-160)
  echo "skip: $model ($http_status) $reason" >&2
done

echo "error: no model in the chain produced an image" >&2
exit 1
