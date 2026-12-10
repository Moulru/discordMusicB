#!/bin/bash
# 2026-05-16: 매일 새벽 05:00 (KST) 실행되는 업데이트 + 재시작 스크립트
# launchd(macOS) 또는 cron 등 스케줄러에서 매일 호출

cd "$(dirname "$0")"

LOG="update.log"
TMUX=/opt/homebrew/bin/tmux  # 2026-10-31: 봇은 전용 서버(-L musicbot) 사용
PIP=./venv/bin/pip
SESSION_NAME="musicbot"

log() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $*" | tee -a "$LOG"
}

log "===================== 일일 업데이트 시작 ====================="

# 1) 봇 종료
if "$TMUX" -L musicbot has-session -t "$SESSION_NAME" 2>/dev/null; then
    log "tmux 세션 '$SESSION_NAME' 종료 중..."
    "$TMUX" -L musicbot kill-session -t "$SESSION_NAME"
    sleep 2
else
    log "tmux 세션 '$SESSION_NAME' 미실행 상태."
fi

# 2026-10-31: bot.log 5MB 초과 시 bot.log.1로 교체 (봇 종료 직후라 쓰는 프로세스 없음, 백업 1개만 유지)
if [ -f bot.log ] && [ "$(stat -f %z bot.log 2>/dev/null || stat -c %s bot.log)" -gt 5242880 ]; then
    mv -f bot.log bot.log.1
    log "bot.log 로테이션 완료 (→ bot.log.1)"
fi

# 2) 업데이트 대상 패키지 (봇이 의존하는 핵심만)
# 2026-12-11: yt-dlp-ejs 추가 — yt-dlp 업데이트 시 요구 버전이 함께 올라감
TARGETS=("discord.py" "yt-dlp" "yt-dlp-ejs" "PyNaCl")

# 3) 업데이트 가능 목록 확인
log "pip --outdated 확인 중..."
OUTDATED=$($PIP list --outdated --format=columns 2>>"$LOG")
echo "$OUTDATED" | tee -a "$LOG"

# 4) 대상 중 업데이트 가능한 것만 골라서 설치
NEEDS_UPDATE=()
for pkg in "${TARGETS[@]}"; do
    # case-insensitive 매칭 (discord.py 등 케이스 다양)
    if echo "$OUTDATED" | awk '{print tolower($1)}' | grep -qx "$(echo "$pkg" | tr 'A-Z' 'a-z')"; then
        NEEDS_UPDATE+=("$pkg")
    fi
done

if [ ${#NEEDS_UPDATE[@]} -eq 0 ]; then
    log "업데이트할 패키지 없음. 현재 버전 유지."
else
    log "업데이트 대상: ${NEEDS_UPDATE[*]}"
    $PIP install -U "${NEEDS_UPDATE[@]}" 2>&1 | tee -a "$LOG"
    log "업데이트 완료."
fi

# 5) 봇 재시작
log "봇 재시작 중..."
./start_bot.sh 2>&1 | tee -a "$LOG"

log "===================== 일일 업데이트 종료 ====================="
echo "" | tee -a "$LOG"
