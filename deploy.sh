#!/usr/bin/env bash
# GitHub Pages 배포 스크립트 — 저장소가 만들어진 뒤에 실행한다.
# 사용법: bash work/gh-pages-class101/deploy.sh [저장소이름]
#   저장소이름 기본값: mincinema.github.io  (URL: https://mincinema.github.io/ )
#   다른 이름 예:      class101-film         (URL: https://mincinema.github.io/class101-film/ )
set -euo pipefail

OWNER=mincinema
REPO="${1:-mincinema.github.io}"
cd "$(dirname "$0")"

if [ ! -d .git ]; then
  git init -q -b main
  git config user.name "mincinema"
  git config user.email "mincinema@users.noreply.github.com"
fi
git add -A
git commit -q -m "영화의 이해: 한 편의 영화가 만들어지고 배급되기까지 — 클래스101 강의 소개 페이지" || echo "(변경 없음: 커밋 생략)"

git remote remove origin 2>/dev/null || true
git remote add origin "https://github.com/${OWNER}/${REPO}.git"
# GitHub에서 README를 넣어 저장소를 만든 경우를 대비해 rebase 후 재시도
git push -u origin main || { git pull --rebase origin main && git push -u origin main; }

echo "== GitHub Pages 활성화 시도 =="
gh api -X POST "/repos/${OWNER}/${REPO}/pages" \
  -f build_type=legacy \
  -f 'source[branch]=main' \
  -f 'source[path]=/' >/dev/null 2>&1 \
  && echo "Pages API 활성화 요청 성공" \
  || echo "Pages API 차단됨 → github.com/${OWNER}/${REPO}/settings/pages 에서 Source: Deploy from a branch / main / (root) 선택 필요"

if [ "$REPO" = "${OWNER}.github.io" ]; then
  URL="https://${OWNER}.github.io/"
else
  URL="https://${OWNER}.github.io/${REPO}/"
fi
echo "예상 URL: ${URL}"

echo "== 배포 대기 (최대 5분) =="
for i in $(seq 1 30); do
  CODE=$(curl -s -o /dev/null -w '%{http_code}' "$URL" || true)
  echo "  시도 ${i}: HTTP ${CODE}"
  if [ "$CODE" = "200" ]; then
    echo "배포 완료: ${URL}"
    exit 0
  fi
  sleep 10
done
echo "5분 안에 200 응답 없음 — Pages 빌드 상태를 확인해야 함"
gh api "/repos/${OWNER}/${REPO}/pages" 2>&1 | head -20 || true
exit 1
