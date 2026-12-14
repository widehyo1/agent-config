#!/bin/sh
# node 웹앱 저장소를 macOS 앱 번들로 만든다: /Applications/<APP_NAME>.app
#   사용: make-app.sh [저장소 경로]   (just -g mac app)
#   설정: 저장소 루트의 .local-app.env (없으면 package.json으로 추정해 만들고 멈춘다)
#
# 앱을 열면: 화면 소스가 빌드보다 새로우면 다시 빌드 → 서버가 소스보다 오래되었으면 다시 띄움 → 전용 Chrome 창(--app).
# 창을 모두 닫으면 앱이 띄운 서버를 끈다.
#
# 이 형태인 이유 (겪은 문제):
# - 실행 파일을 셸 스크립트로 두거나 LSUIElement를 켜면 LaunchServices가 shell-script/ui-element로 등록해
#   Spotlight 앱 검색에 나오지 않는다 → 실행 파일은 osacompile 애플릿(서명된 Mach-O), 셸 스크립트는 Resources/launch.sh.
# - 애플릿은 launch.sh를 백그라운드로 띄우고 바로 끝난다(Dock 아이콘이 남지 않음).
# - 앱을 다시 열어도 Chrome은 열린 창을 앞으로 가져올 뿐이고, 캐시 헤더가 없으면 옛 index.html을 계속 쓴다
#   → 실행 URL에 빌드 시각(?b=)을 붙이고, 서버는 HTML에 Cache-Control: no-cache를 보내야 한다(just -g mac doctor로 점검).
# - Chrome이 이미 떠 있으면 바로 돌아오므로, 그 프로필의 Chrome이 끝날 때까지 기다린 뒤 서버를 끈다.
# - 페이지 lang이 일본어 등이면 번역 팝업이 뜬다 → --disable-features=Translate, 페이지에도 translate="no".
set -eu

ROOT=$(cd "${1:-.}" && pwd)
ROOT=$(git -C "$ROOT" rev-parse --show-toplevel 2>/dev/null || echo "$ROOT")
ENV_FILE="$ROOT/.local-app.env"
q() { printf "'%s'" "$(printf %s "$1" | sed "s/'/'\\\\''/g")"; }

if [ ! -f "$ENV_FILE" ]; then
  [ -f "$ROOT/package.json" ] || { echo "package.json이 없습니다: $ROOT (node 웹앱 저장소에서 실행하세요)" >&2; exit 1; }
  name=$(node -p 'const n=require(process.argv[1]).name||"app"; n.replace(/^@.*\//,"").replace(/(^|[-_])(\w)/g,(_,a,b)=>b.toUpperCase())' "$ROOT/package.json" 2>/dev/null || basename "$ROOT")
  build=$(node -p 'require(process.argv[1]).scripts?.build ? "npm run build --silent" : ""' "$ROOT/package.json" 2>/dev/null || true)
  icon=$(cd "$ROOT" && ls tools/app-icon.png icon.png assets/icon.png 2>/dev/null | head -1 || true)
  cat > "$ENV_FILE" <<EOF
# just -g mac app 설정 (sh 문법, 저장소 루트 기준 경로). 고친 뒤 just -g mac app 을 다시 실행한다.
APP_NAME=$(q "$name")
APP_ID=$(q "local.$(echo "$name" | tr 'A-Z' 'a-z').launcher")
# 서버 실행 명령. 서버가 127.0.0.1:PORT에 떠야 한다. PATH에 앱이 찾은 node가 먼저 온다.
START='node server.js'
# 포트. PORT_CMD가 있으면 그 출력을 쓴다(예: 설정 파일에서 읽기).
PORT=3000
PORT_CMD=''
# 살아 있는지 확인할 경로(200을 돌려줘야 한다)
HEALTH='/'
# 화면 빌드 명령과 결과 파일. BUILD_OUT보다 새로운 WEB_SRC가 있으면 앱을 열 때 다시 빌드한다. 빌드가 없으면 BUILD=''.
BUILD=$(q "$build")
BUILD_OUT='dist/index.html'
WEB_SRC='src'
# 이 경로가 서버보다 새로우면 앱을 열 때 서버를 다시 띄운다
SERVER_SRC='src package.json'
ICON=$(q "$icon")
WINDOW='1100,800'
EOF
  echo "설정 파일을 만들었습니다: $ENV_FILE"
  echo "START·PORT·HEALTH·BUILD_OUT 등을 저장소에 맞게 고친 뒤 다시 실행하세요."
  exit 2
fi

APP_NAME= APP_ID= START= PORT=3000 PORT_CMD= HEALTH=/ BUILD= BUILD_OUT= WEB_SRC= SERVER_SRC= ICON= WINDOW=1100,800
. "$ENV_FILE"
: "${APP_NAME:?APP_NAME이 비었습니다}" "${APP_ID:?APP_ID가 비었습니다}" "${START:?START가 비었습니다}"
APP_DIR=${APP_DIR:-/Applications}
APP="$APP_DIR/$APP_NAME.app"
[ -w "$APP_DIR" ] || { echo "$APP_DIR에 쓸 수 없습니다. APP_DIR=~/Applications 로 다시 실행하세요." >&2; exit 1; }

# 같은 이름의 다른 앱을 지우지 않는다
if [ -e "$APP" ]; then
  old=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$APP/Contents/Info.plist" 2>/dev/null || true)
  [ "$old" = "$APP_ID" ] || { echo "$APP 은(는) 다른 앱입니다(번들 ID: ${old:-없음}). APP_NAME을 바꾸세요." >&2; exit 1; }
fi

# node: 저장소 .nvmrc 버전(nvm) → PATH의 node
NODE=
if [ -f "$ROOT/.nvmrc" ]; then
  WANT=$(tr -d 'v \n' < "$ROOT/.nvmrc")
  NODE="${NVM_DIR:-$HOME/.nvm}/versions/node/v$WANT/bin/node"
  [ -x "$NODE" ] || NODE=$(ls -d "${NVM_DIR:-$HOME/.nvm}"/versions/node/v"$WANT"*/bin/node 2>/dev/null | tail -1 || true)
fi
[ -n "$NODE" ] && [ -x "$NODE" ] || NODE=$(command -v node || true)
[ -n "$NODE" ] && [ -x "$NODE" ] || { echo "node를 찾지 못했습니다" >&2; exit 1; }
export PATH="$(dirname "$NODE"):$PATH"

if [ -n "$BUILD" ]; then
  echo "화면 빌드: $BUILD"
  (cd "$ROOT" && sh -c "$BUILD")
fi

echo "앱 만들기: $APP"
rm -rf "$APP"
osacompile -o "$APP" -e 'do shell script quoted form of (POSIX path of (path to me) & "Contents/Resources/launch.sh") & " >/dev/null 2>&1 &"'
PL="$APP/Contents/Info.plist"
plutil -replace CFBundleName -string "$APP_NAME" "$PL"
plutil -replace CFBundleIdentifier -string "$APP_ID" "$PL"
plutil -replace CFBundleVersion -string 1 "$PL"

if [ -n "$ICON" ] && [ -f "$ROOT/$ICON" ]; then
  SET=$(mktemp -d)/AppIcon.iconset
  mkdir -p "$SET"
  for s in 16 32 128 256 512; do
    sips -z $s $s "$ROOT/$ICON" --out "$SET/icon_${s}x${s}.png" >/dev/null
    sips -z $((s * 2)) $((s * 2)) "$ROOT/$ICON" --out "$SET/icon_${s}x${s}@2x.png" >/dev/null
  done
  iconutil -c icns "$SET" -o "$APP/Contents/Resources/applet.icns"
  rm -rf "$(dirname "$SET")"
  rm -f "$APP/Contents/Resources/Assets.car"   # 있으면 이것이 아이콘으로 쓰인다
  plutil -remove CFBundleIconName "$PL" 2>/dev/null || true
fi

L="$APP/Contents/Resources/launch.sh"
{
  echo '#!/bin/sh'
  for v in ROOT NODE APP_NAME START PORT PORT_CMD HEALTH BUILD BUILD_OUT WEB_SRC SERVER_SRC WINDOW; do
    eval "printf '%s=%s\n' $v \"\$(q \"\$$v\")\""
  done
  cat <<'EOF'
export PATH="$(dirname "$NODE"):$PATH"
LOG="$HOME/Library/Logs/$APP_NAME.log"
SUPPORT="$HOME/Library/Application Support/$APP_NAME"
PROFILE="$SUPPORT/chrome"
PIDFILE="$SUPPORT/server.pid"
CHROME="/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
mkdir -p "$SUPPORT"
alert() { osascript -e "display alert \"$APP_NAME\" message \"$1\""; }
cd "$ROOT" || { alert "저장소를 찾지 못했습니다: $ROOT. just -g mac app 을 다시 실행하세요."; exit 1; }
[ -x "$NODE" ] || { alert "node를 찾지 못했습니다: $NODE. just -g mac app 을 다시 실행하세요."; exit 1; }
echo "--- $(date '+%F %T') 시작" >> "$LOG"

if [ -n "$PORT_CMD" ]; then P=$(sh -c "$PORT_CMD" 2>>"$LOG") && [ -n "$P" ] && PORT=$P; fi
URL="http://127.0.0.1:$PORT/"
up() { curl -fs -o /dev/null --max-time 1 "http://127.0.0.1:$PORT$HEALTH"; }

# 화면 소스가 빌드보다 새로우면 다시 빌드
if [ -n "$BUILD" ] && { [ ! -f "$BUILD_OUT" ] || [ -n "$(find $WEB_SRC -newer "$BUILD_OUT" -print -quit 2>/dev/null)" ]; }; then
  sh -c "$BUILD" >> "$LOG" 2>&1
fi

# 떠 있는 서버가 소스보다 오래되었으면(앱이 띄운 기록이 없거나 그 뒤로 소스가 바뀜) 끄고 다시 띄운다.
# 작업 디렉터리가 이 저장소인 프로세스일 때만 끈다.
if up && { [ ! -f "$PIDFILE" ] || [ -n "$(find $SERVER_SRC -newer "$PIDFILE" -print -quit 2>/dev/null)" ]; }; then
  OLD=$(lsof -tiTCP:"$PORT" -sTCP:LISTEN 2>/dev/null | head -1)
  if [ -n "$OLD" ] && [ "$(lsof -a -p "$OLD" -d cwd -Fn 2>/dev/null | sed -n 's/^n//p')" = "$ROOT" ]; then
    echo "오래된 서버 $OLD 를 다시 띄움" >> "$LOG"
    kill "$OLD"
    i=0
    while up && [ $i -lt 50 ]; do i=$((i + 1)); sleep 0.1; done
  fi
fi

SERVER=
if ! up; then
  sh -c "exec $START" >> "$LOG" 2>&1 &
  SERVER=$!
  echo "$SERVER" > "$PIDFILE"
  i=0
  until up; do
    i=$((i + 1))
    if [ $i -gt 150 ] || ! kill -0 "$SERVER" 2>/dev/null; then
      alert "서버를 띄우지 못했습니다. $LOG 를 보세요."
      kill "$SERVER" 2>/dev/null
      rm -f "$PIDFILE"
      exit 1
    fi
    sleep 0.1
  done
fi

STAMP=$( [ -n "$BUILD_OUT" ] && stat -f %m "$BUILD_OUT" 2>/dev/null || date +%s )
if [ -x "$CHROME" ]; then
  "$CHROME" --user-data-dir="$PROFILE" --no-first-run --no-default-browser-check --disable-features=Translate \
    --app="${URL}?b=$STAMP" --window-size="$WINDOW" >> "$LOG" 2>&1
  if [ -n "$SERVER" ]; then
    while pgrep -qf -- "--user-data-dir=$PROFILE"; do sleep 2; done
    kill "$SERVER" 2>/dev/null
    # 그사이 다른 실행이 서버를 다시 띄웠으면 그 기록은 남긴다
    [ "$(cat "$PIDFILE" 2>/dev/null)" = "$SERVER" ] && rm -f "$PIDFILE"
  fi
else
  open "${URL}?b=$STAMP"   # Chrome이 없으면 기본 브라우저. 서버는 계속 떠 있다.
fi
echo "--- $(date '+%F %T') 끝" >> "$LOG"
EOF
} > "$L"
chmod +x "$L"

codesign --force --deep -s - "$APP"
LSREG=/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister
[ -x "$LSREG" ] && "$LSREG" -f "$APP" || true

echo "완료: $APP  (점검: just -g mac doctor)"
