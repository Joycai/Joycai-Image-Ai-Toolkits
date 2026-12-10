#!/bin/bash
# Direct downloads only. Mac App Store archives use a separate workflow.
set -euo pipefail

usage() {
    echo "Usage: $0 --distribution direct [--adhoc | --developer-id] [--skip-notarize]" >&2
    echo "Default: ad-hoc signing (CI compatible). Developer ID requires a local certificate." >&2
    exit 2
}
[[ "${1:-}" == "--distribution" && "${2:-}" == "direct" ]] || usage
shift 2
mode="adhoc"
notarize=1
while [[ $# -gt 0 ]]; do
    case "$1" in
        --adhoc) mode="adhoc" ;;
        --developer-id) mode="developer-id" ;;
        --skip-notarize) notarize=0 ;;
        *) usage ;;
    esac
    shift
done

cd "$(dirname "$0")/.."
PROJECT_ROOT="$PWD"
APP_NAME="Joycai Image AI Toolkits Direct"
BUILD_DIR="$PROJECT_ROOT/build/macos/Build/Products/Release"
APP_PATH="$BUILD_DIR/$APP_NAME.app"
STAGING_DIR="$PROJECT_ROOT/build/macos/dmg_staging"
OUTPUT_DIR="$PROJECT_ROOT/build/dist"
DMG_NAME="Joycai-Image-Ai-Toolkits-Direct-Installer"
TEAM_ID="${TEAM_ID:-H9WK585493}"
SIGNING_IDENTITY="${SIGNING_IDENTITY:-Developer ID Application: Cai Zhengxu ($TEAM_ID)}"
NOTARY_PROFILE="${NOTARY_PROFILE:-joycai-notary}"

if [[ "$mode" == "developer-id" ]]; then
    # Check identity and credentials before deleting/rebuilding local products.
    security find-identity -v -p codesigning | python3 -c '
import sys
identity = sys.argv[1]
if identity not in sys.stdin.read():
    sys.exit("Missing Developer ID signing identity: " + identity)
' "$SIGNING_IDENTITY"
    if [[ "$notarize" == "1" ]]; then
        if [[ -n "${NOTARY_KEY:-}" ]]; then
            : "${NOTARY_KEY_ID:?Set NOTARY_KEY_ID}" "${NOTARY_ISSUER:?Set NOTARY_ISSUER}"
            notary_args=(--key "$NOTARY_KEY" --key-id "$NOTARY_KEY_ID" --issuer "$NOTARY_ISSUER")
        else
            notary_args=(--keychain-profile "$NOTARY_PROFILE")
        fi
        xcrun notarytool history "${notary_args[@]}" >/dev/null
        DMG_NAME="Joycai-Image-Ai-Toolkits-Direct-Notarized-Installer"
    else
        DMG_NAME="Joycai-Image-Ai-Toolkits-Direct-Signed-Unnotarized-Installer"
    fi
fi

# These are fixed, project-relative targets; never delete outside this checkout.
[[ "$PROJECT_ROOT/build/macos" == "$PWD/build/macos" ]] || exit 1
printf 'Building %s direct download...\n' "$mode"
rm -rf "$PROJECT_ROOT/build/macos"
flutter pub get
dart tool/merge_l10n.dart
flutter gen-l10n
# Build ad-hoc first: the global xcconfig must not force Developer ID signing
# onto generated Swift-package resource targets. Re-sign from the inside out.
XCODE_XCCONFIG_FILE="$PROJECT_ROOT/build_script/macos_direct.xcconfig" \
    flutter build macos --release --dart-define=JOYCAI_DIRECT_DISTRIBUTION=true
[[ -d "$APP_PATH" ]] || { echo "Missing app: $APP_PATH" >&2; exit 1; }

if [[ "$mode" == "developer-id" ]]; then
    ENTITLEMENTS="$PROJECT_ROOT/build/macos/Direct.DeveloperID.entitlements"
    python3 - "$ENTITLEMENTS" "$APP_PATH" "$SIGNING_IDENTITY" <<'PY'
import pathlib
import plistlib
import subprocess
import sys

entitlements_path, app_path, identity = sys.argv[1:]
app = pathlib.Path(app_path)
entitlements = plistlib.loads(pathlib.Path('macos/Runner/Direct.entitlements').read_bytes())
# All embedded code receives the same team, so library validation can stay on.
entitlements.pop('com.apple.security.cs.disable-library-validation', None)
pathlib.Path(entitlements_path).write_bytes(plistlib.dumps(entitlements))
suffixes = ('.framework', '.xpc', '.appex', '.app', '.dylib')
nested = [p for p in app.rglob('*') if not p.is_symlink() and p.name.endswith(suffixes)]
for target in sorted(nested, key=lambda p: len(p.parts), reverse=True):
    subprocess.run(['codesign', '--force', '--sign', identity, '--options', 'runtime',
                    '--timestamp', str(target)], check=True)
subprocess.run(['codesign', '--force', '--sign', identity, '--options', 'runtime',
                '--timestamp', '--entitlements', entitlements_path, str(app)], check=True)
PY
fi
python3 build_script/verify_macos_direct.py "$APP_PATH" --distribution "$mode" --team-id "$TEAM_ID"

mkdir -p "$STAGING_DIR" "$OUTPUT_DIR"
ditto "$APP_PATH" "$STAGING_DIR/$APP_NAME.app"
ln -s /Applications "$STAGING_DIR/Applications"
DMG_PATH="$OUTPUT_DIR/$DMG_NAME.dmg"
hdiutil create -volname "$APP_NAME" -srcfolder "$STAGING_DIR" -ov -format UDZO "$DMG_PATH"

if [[ "$mode" == "developer-id" ]]; then
    codesign --force --sign "$SIGNING_IDENTITY" --timestamp "$DMG_PATH"
    codesign --verify --strict "$DMG_PATH"
    if [[ "$notarize" == "1" ]]; then
        # Persist Apple's submission ID even during a long first-time review.
        # A nonzero result or status other than Accepted must never ship.
        NOTARY_SUBMISSION="$OUTPUT_DIR/$DMG_NAME.notary-submission.json"
        NOTARY_RESULT="$OUTPUT_DIR/$DMG_NAME.notary.json"
        xcrun notarytool submit "$DMG_PATH" "${notary_args[@]}" \
            --output-format json > "$NOTARY_SUBMISSION"
        submission_id="$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["id"])' "$NOTARY_SUBMISSION")"
        printf 'Apple submission: %s (saved to %s)\n' "$submission_id" "$NOTARY_SUBMISSION"
        xcrun notarytool wait "$submission_id" "${notary_args[@]}" --timeout 1h \
            --output-format json > "$NOTARY_RESULT"
        python3 - "$NOTARY_RESULT" <<'PY'
import json
import pathlib
import sys
result = json.loads(pathlib.Path(sys.argv[1]).read_text())
print('Notarization:', result.get('status'), 'submission:', result.get('id'))
if result.get('status') != 'Accepted':
    sys.exit('Notarization not accepted; use notarytool log with the saved submission ID.')
PY
        xcrun stapler staple "$DMG_PATH"
        xcrun stapler validate "$DMG_PATH"
        # Copying into a DMG preserves the app signature. Apple's submission
        # covers nested code too; staple the local app for offline validation.
        xcrun stapler staple "$APP_PATH"
        xcrun stapler validate "$APP_PATH"
        spctl --assess --type execute --verbose=2 "$APP_PATH"
        spctl --assess --type open --context context:primary-signature --verbose=2 "$DMG_PATH"
    fi
fi

# Exact fixed staging target, verified above; preserve all other build fixtures.
rm -rf "$STAGING_DIR"
printf 'Success (%s): %s\n' "$mode" "$DMG_PATH"
