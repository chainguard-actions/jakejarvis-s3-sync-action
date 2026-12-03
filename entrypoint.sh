#!/bin/sh

set -e

if [ -z "$AWS_S3_BUCKET" ]; then
  echo "AWS_S3_BUCKET is not set. Quitting."
  exit 1
fi

if [ -z "$AWS_ACCESS_KEY_ID" ]; then
  echo "AWS_ACCESS_KEY_ID is not set. Quitting."
  exit 1
fi

if [ -z "$AWS_SECRET_ACCESS_KEY" ]; then
  echo "AWS_SECRET_ACCESS_KEY is not set. Quitting."
  exit 1
fi

# Default to us-east-1 if AWS_REGION not set.
if [ -z "$AWS_REGION" ]; then
  AWS_REGION="us-east-1"
fi

# Create a dedicated profile for this action to avoid conflicts
# with past/future actions.
# https://github.com/jakejarvis/s3-sync-action/issues/1
aws configure --profile s3-sync-action <<-EOF > /dev/null 2>&1
${AWS_ACCESS_KEY_ID}
${AWS_SECRET_ACCESS_KEY}
${AWS_REGION}
text
EOF

# Sync using our dedicated profile and suppress verbose messages.
# All other flags are optional via the `args:` directive.
#
# Upstream passed the user's args through `sh -c`, so quoting inside them
# (e.g. --exclude '.git/*') was honored. Keep that with a quote-aware xargs
# split, which never evaluates the value as shell code.
USER_ARGS="$*"
set -- "${SOURCE_DIR:-.}" "s3://${AWS_S3_BUCKET}/${DEST_DIR}" \
  --profile s3-sync-action \
  --no-progress
if [ -n "$AWS_S3_ENDPOINT" ]; then
  set -- "$@" --endpoint-url "$AWS_S3_ENDPOINT"
fi
if [ -n "$USER_ARGS" ]; then
  # Fails on an unmatched quote instead of silently dropping arguments.
  printf '%s' "$USER_ARGS" | xargs -r true >/dev/null
  printf '%s' "$USER_ARGS" | xargs -r sh -c 'exec aws s3 sync "$@"' sh "$@"
else
  aws s3 sync "$@"
fi

# Clear out credentials after we're done.
# We need to re-run `aws configure` with bogus input instead of
# deleting ~/.aws in case there are other credentials living there.
# https://forums.aws.amazon.com/thread.jspa?threadID=148833
aws configure --profile s3-sync-action <<-EOF > /dev/null 2>&1
null
null
null
text
EOF
