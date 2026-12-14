# 현재 저장소(node 웹앱)를 /Applications/<이름>.app 으로 설치. 설정은 저장소 루트 .local-app.env (없으면 만들고 멈춘다)
[no-cd]
app:
    @sh "{{ source_directory() }}/make-app.sh" "$PWD"

# 설치한 앱 점검: Spotlight 앱 검색 대상인지, 서명, 서버 캐시 헤더, 번역 안 함 표시
[no-cd]
doctor:
    @sh "{{ source_directory() }}/doctor.sh" "$PWD"
