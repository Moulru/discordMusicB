#!/bin/bash
# 2026-05-16: tmux 세션 시작 헬퍼 (idempotent - 이미 떠있으면 스킵)
# launchd에서 로그인 시 자동 호출됨

cd "$(dirname "$0")"

SESSION_NAME="musicbot"
# 2026-10-31: 봇 전용 tmux 서버(-L musicbot). 다른 세션과 서버를 공유하면 백그라운드 분류가 상속돼 오디오 타이밍이 밀림
# -f /dev/null: 사용자 tmux.conf(continuum 자동 복원/저장) 미적용 → 세션 복제·복원 파일 덮어쓰기 방지
TMUX_BOT="/opt/homebrew/bin/tmux -L musicbot -f /dev/null"

# 이미 같은 이름 세션이 있으면 종료
if $TMUX_BOT has-session -t "$SESSION_NAME" 2>/dev/null; then
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] tmux 세션 '$SESSION_NAME' 이미 실행 중. 스킵."
    exit 0
fi

# 새 detached 세션으로 봇 실행
$TMUX_BOT new-session -d -s "$SESSION_NAME" -c "$(pwd)" './run.sh'
echo "[$(date '+%Y-%m-%d %H:%M:%S')] tmux 세션 '$SESSION_NAME' 시작 완료."
