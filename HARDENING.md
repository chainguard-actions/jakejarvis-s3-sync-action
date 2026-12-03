<!-- markdownlint-disable -->

# Hardening Report: jakejarvis--s3-sync-action/v0.5.1

> This file was generated automatically by the hardening agent.

**Policy SHA:** `374911c4be584df24e6da57af2d990570ef0f859`

**Test Policy SHA:** `843adf9e4b8f85d0c08b27b9d0b09dd094b54702`

**Harden Agent Version:** `2`

Action **jakejarvis--s3-sync-action/v0.5.1** was hardened automatically. 1 finding(s) were identified and resolved across 1 iteration(s).

## Findings Fixed

### script-injection (severity: high)

Rule (b): entrypoint.sh builds a command string and passes it to `sh -c`: `sh -c "aws s3 sync ${SOURCE_DIR:-.} s3://${AWS_S3_BUCKET}/${DEST_DIR} --profile s3-sync-action --no-progress ${ENDPOINT_APPEND} $*"`. The values come from the calling workflow: the container args ($*) and the env vars SOURCE_DIR, AWS_S3_BUCKET, DEST_DIR and AWS_S3_ENDPOINT (through ENDPOINT_APPEND). They are expanded unquoted inside a string that a second shell parses. Shell metacharacters in any of them (;, |, &, $(...), backticks) run as commands. Fix: drop `sh -c` and call aws directly with quoted arguments, e.g. `aws s3 sync "${SOURCE_DIR:-.}" "s3://${AWS_S3_BUCKET}/${DEST_DIR}" --profile s3-sync-action --no-progress ${AWS_S3_ENDPOINT:+--endpoint-url "$AWS_S3_ENDPOINT"} "$@"`.

Locations:

- `entrypoint.sh:41`

## Iteration Notes

### Iteration 1

**Fixes applied:** script-injection

**Notes:**

entrypoint.sh no longer builds a command string for `sh -c`. SOURCE_DIR, the s3://bucket/dest path and AWS_S3_ENDPOINT are now passed to aws as quoted positional parameters, set up with POSIX `set --` because the image is Alpine and the script is /bin/sh. Upstream ran the user's container args ($*) through sh -c, so quoting in them (e.g. --exclude '.git/*') worked. I kept that by splitting them with xargs, which honours quotes but never evaluates anything. A pre-check with `xargs -r true` makes an unmatched quote fail the step instead of silently dropping arguments. The xargs split is guarded so an empty args value adds no extra argument. I removed the ENDPOINT_APPEND variable, which nothing uses any more.

