#!/bin/bash
set -euo pipefail
if [[ $# -ne 10 ]]; then
  echo "usage: $0 --version X --build N --minimum-version X --minimum-build N --update-url URL" >&2
  exit 2
fi
while [[ $# -gt 0 ]]; do
  case "$1" in
    --version) VERSION="$2"; shift 2;;
    --build) BUILD="$2"; shift 2;;
    --minimum-version) MIN_VERSION="$2"; shift 2;;
    --minimum-build) MIN_BUILD="$2"; shift 2;;
    --update-url) UPDATE_URL="$2"; shift 2;;
    *) echo "unknown argument: $1" >&2; exit 2;;
  esac
done
[[ "$UPDATE_URL" == https://* ]] || { echo "update URL must be HTTPS" >&2; exit 2; }
python3 - "$UPDATE_URL" <<'PYEOF1'
import sys
from urllib.parse import urlparse
url = urlparse(sys.argv[1])
host = (url.hostname or '').lower()
path = url.path.rstrip('/')
if host not in {'apps.apple.com', 'testflight.apple.com', 'github.com'}:
    raise SystemExit(f'untrusted update destination host: {host}')
if host == 'github.com' and (path.endswith('/releases') or path == '/releases'):
    raise SystemExit('generic GitHub releases index is not proof of update availability; use a release tag or asset URL')
PYEOF1
STATUS=$(curl -L -sS -o /dev/null -w '%{http_code}' --max-time 10 "$UPDATE_URL")
[[ "$STATUS" == 200 ]] || { echo "refusing to advance minimum: update destination returned HTTP $STATUS" >&2; exit 1; }
python3 - "$VERSION" "$BUILD" "$MIN_VERSION" "$MIN_BUILD" "$UPDATE_URL" <<'PYEOF2'
import json,sys,datetime
version,build,min_version,min_build,url=sys.argv[1:]
for value in (version,min_version):
    parts=value.split('.')
    assert parts and all(p.isdigit() for p in parts), f'invalid semantic version: {value}'
manifest={
  'platform':'macos','channel':'direct','latestVersion':version,'latestBuild':int(build),
  'minimumSupportedVersion':min_version,'minimumSupportedBuild':int(min_build),'forceUpdate':True,
  'updateURL':url,'message':'Update required to continue using Siri AI.',
  'expiresAt':(datetime.datetime.now(datetime.UTC)+datetime.timedelta(days=365)).replace(microsecond=0).isoformat().replace('+00:00','Z')
}
with open('release/update-manifest.json','w') as f:
    json.dump(manifest,f,indent=2)
    f.write('\n')
print('validated update destination and wrote release/update-manifest.json')
PYEOF2
