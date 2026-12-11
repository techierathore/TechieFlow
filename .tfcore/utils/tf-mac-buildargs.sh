#!/usr/bin/env bash
# tf-mac-buildargs.sh <project.csproj> — the extra build arguments of a Mac Catalyst head, one per line (tf-verify-boot.sh).
#
# Verify:Mac:BuildArgs in the test settings (a JSON array, or one argument per line) is used as given; {codesign-identity}
# is this Mac's first Apple Development certificate. With none given, an app that keeps its sign-in in the Keychain is
# built signed: the project's own Platforms/MacCatalyst/*.plist holding keychain-access-groups, the free team profile
# "Mac Catalyst Team Provisioning Profile: <ApplicationId>" when Xcode has made one here, and that certificate. An
# unsigned build of such an app fails its sign-in with MissingEntitlement (Chatur TF-063, 10 Dec 2026: the app said
# "Could not reach App Manager", and no screen behind Sign in was reached). Notes and warnings go to stderr.
# Verify:Mac:BuildArgs is read here, not listed in tf-verify-boot.sh's header. A WARN goes out when the code keeps
# secrets in the Keychain (SecureStorage) and the build gets no signing arguments: its sign-in will fail.
set -u
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT="${1:?usage: tf-mac-buildargs.sh <project.csproj>}"; PDIR="$(dirname "$PROJECT")"
MBA="$(python3 "$HERE/tf-testsettings.py" get Verify:Mac:BuildArgs 2>/dev/null)"
if [[ -z "$MBA" ]]; then
  ENT="$(grep -ls keychain-access-groups "$PDIR"/Platforms/MacCatalyst/*.plist 2>/dev/null | head -1)"
  APPID="$(sed -n 's:.*<ApplicationId>\([^<$]*\)</ApplicationId>.*:\1:p' "$PROJECT" | head -1)"
  PROF="Mac Catalyst Team Provisioning Profile: $APPID"
  if [[ -n "$ENT" && -n "$APPID" ]] && grep -lqs "$PROF" "$HOME/Library/Developer/Xcode/UserData/Provisioning Profiles/"* "$HOME/Library/MobileDevice/Provisioning Profiles/"* 2>/dev/null; then
    MBA="$(python3 -c 'import json,sys; print(json.dumps(["-p:EnableCodeSigning=true", "-p:CodesignKey={codesign-identity}", "-p:CodesignProvision=" + sys.argv[1], "-p:CodesignEntitlements=" + sys.argv[2]]))' "$PROF" "${ENT#"$PDIR"/}")"
    echo "note the Mac head is built signed with ${ENT#"$PDIR"/} and the profile \"$PROF\": the app keeps its sign-in in the Keychain" >&2
  elif [[ -n "$ENT" ]]; then
    echo "WARN $PROJECT keeps its sign-in in the Keychain (${ENT#"$PDIR"/}) and this Mac has no team profile \"$PROF\": the Mac head is built unsigned and its sign-in fails (MissingEntitlement); give the build's arguments in Verify:Mac:BuildArgs" >&2
  fi
fi
if [[ -z "$MBA" ]]; then
  grep -rqs --include='*.cs' 'SecureStorage' "$PDIR" "$(dirname "$PDIR")" && echo "WARN $PROJECT: the Mac app keeps secrets in the Keychain (SecureStorage) and is built unsigned, so signing in fails (MissingEntitlement); give the signed build's arguments in Verify:Mac:BuildArgs, {codesign-identity} for the certificate (Chatur TF-063)" >&2
  exit 0
fi
CSID=""
if grep -q '{codesign-identity}' <<<"$MBA"; then
  CSID="$(security find-identity -v -p codesigning 2>/dev/null | sed -n 's/.*"\(Apple Development: [^"]*\)".*/\1/p' | head -1)"
  [[ -n "$CSID" ]] || { echo "WARN no Apple Development certificate on this Mac: the Mac head is built unsigned" >&2; exit 0; }
fi
python3 -c 'import json,sys
s, ident = sys.argv[1], sys.argv[2]
try: v = json.loads(s)
except ValueError: v = s.splitlines()
for a in (v if isinstance(v, list) else [str(v)]):
    if str(a).strip(): print(str(a).replace("{codesign-identity}", ident))' "$MBA" "$CSID"
