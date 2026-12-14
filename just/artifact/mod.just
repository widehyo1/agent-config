# 아티팩트 원본(.html 조각/.md)을 혼자 열리는 공유용 HTML로 변환. src 생략 시 현재 폴더에서 fzf로 고르고, out 생략 시 <원본>.share.html
[no-cd]
share src="" out="":
    #!/bin/sh
    set -eu
    src={{ quote(src) }}
    if [ -z "$src" ]; then
      src=$(find . -maxdepth 4 -type f \( -name '*.html' -o -name '*.md' \) ! -name '*.share.html' ! -path '*/node_modules/*' ! -path '*/.git/*' | fzf --prompt='원본> ' --height=40% --reverse) || exit 1
    fi
    exec ~/session-tools/artifact-share "$src" {{ if out == "" { "" } else { quote(out) } }}
