#!/bin/sh
# just -g mac app 으로 만든 앱 점검. 사용: doctor.sh [저장소 경로]
# 서버 쪽 항목(캐시 헤더, 번역 안 함)은 앱 코드에서 고쳐야 한다. 서버가 떠 있을 때만 점검한다.
ROOT=$(cd "${1:-.}" && pwd)
ROOT=$(git -C "$ROOT" rev-parse --show-toplevel 2>/dev/null || echo "$ROOT")
[ -f "$ROOT/.local-app.env" ] || { echo "설정 파일이 없습니다: $ROOT/.local-app.env (just -g mac app 먼저)"; exit 1; }
APP_NAME= PORT=3000 PORT_CMD= HEALTH=/
. "$ROOT/.local-app.env"
APP="${APP_DIR:-/Applications}/$APP_NAME.app"
fail=0
ok() { echo "✓ $1"; }
ng() { echo "✗ $1"; echo "    → $2"; fail=1; }

[ -d "$APP" ] || { ng "앱이 없습니다: $APP" "just -g mac app"; exit 1; }
LSREG=/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister
flags=$("$LSREG" -dump 2>/dev/null | awk -v p="$APP" '$1=="path:" && index($0,p" ("){f=1} f&&/^bundle flags:/{print; exit}')
case "$flags" in
  *shell-script*|*ui-element*) ng "실행 파일 형식: $flags" "셸 스크립트/LSUIElement 번들은 Spotlight 앱 검색에 안 나온다. just -g mac app 으로 다시 만든다" ;;
  *is-applet*) ok "실행 파일: 애플릿 (Spotlight 앱 검색 대상)" ;;
  *) ng "LaunchServices 등록을 찾지 못함: ${flags:-없음}" "lsregister -f '$APP'" ;;
esac
codesign -v "$APP" 2>/dev/null && ok "서명" || ng "서명이 깨짐" "just -g mac app"
mdfind "kMDItemContentTypeTree == 'com.apple.application' && kMDItemFSName == '$APP_NAME.app'" | grep -qx "$APP" \
  && ok "Spotlight 색인" || ng "Spotlight 색인에 없음" "잠시 뒤 다시 확인. 계속 없으면 mdimport '$APP'"

if [ -n "$PORT_CMD" ]; then P=$(cd "$ROOT" && sh -c "$PORT_CMD" 2>/dev/null) && [ -n "$P" ] && PORT=$P; fi
BASE="http://127.0.0.1:$PORT"
if ! curl -fs -o /dev/null --max-time 1 "$BASE$HEALTH"; then
  echo "- 서버가 떠 있지 않아 서버 항목은 건너뜀 (앱을 연 뒤 다시 실행)"
  exit $fail
fi
cc=$(curl -sI --max-time 2 "$BASE/" | tr -d '\r' | awk -F': ' 'tolower($1)=="cache-control"{print $2}')
case "$cc" in
  *no-cache*|*no-store*|*max-age=0*) ok "HTML Cache-Control: $cc" ;;
  *) ng "HTML Cache-Control: ${cc:-없음}" "서버가 HTML에 Cache-Control: no-cache를 보내야 한다. 없으면 Chrome이 옛 index.html을 계속 쓴다" ;;
esac
if [ "$HEALTH" != "/" ]; then
  acc=$(curl -sI --max-time 2 "$BASE$HEALTH" | tr -d '\r' | awk -F': ' 'tolower($1)=="cache-control"{print $2}')
  case "$acc" in
    *no-store*|*no-cache*) ok "API Cache-Control: $acc" ;;
    *) ng "API Cache-Control: ${acc:-없음}" "API 응답에 Cache-Control: no-store" ;;
  esac
fi
html=$(curl -s --max-time 2 "$BASE/")
lang=$(printf %s "$html" | sed -n 's/.*<html[^>]*lang="\([^"]*\)".*/\1/p' | head -1)
if printf %s "$html" | grep -q 'translate="no"\|content="notranslate"'; then
  ok "번역 안 함 표시"
elif [ -n "$lang" ] && [ "${lang%%-*}" != "ko" ]; then
  ng "lang=\"$lang\"인데 번역 안 함 표시가 없음" "<html translate=\"no\">와 <meta name=\"google\" content=\"notranslate\"> (Chrome 번역 팝업)"
fi
exit $fail
