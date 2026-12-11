#!/usr/bin/env bash
# 배포 서버(172.30.0.10)에서 실행되는 배포 스크립트
# 사용법: deploy.sh <배포경로> <포트>
set -euo pipefail

DEPLOY_DIR="${1:-/home/rocky/spring-sample}"
APP_PORT="${2:-8081}"
APP_NAME="spring-sample"
JAR="$DEPLOY_DIR/app.jar"
NEW_JAR="$DEPLOY_DIR/app.jar.new"
PID_FILE="$DEPLOY_DIR/$APP_NAME.pid"
LOG_DIR="$DEPLOY_DIR/logs"
JAVA_OPTS="${JAVA_OPTS:--Xms256m -Xmx512m}"

mkdir -p "$LOG_DIR"

if [ ! -f "$NEW_JAR" ]; then
  echo "[ERROR] 새 jar 파일이 없습니다: $NEW_JAR"
  exit 1
fi

# 1. 기존 프로세스 종료
if [ -f "$PID_FILE" ] && kill -0 "$(cat "$PID_FILE")" 2>/dev/null; then
  PID=$(cat "$PID_FILE")
  echo "[INFO] 기존 프로세스 종료: PID=$PID"
  kill "$PID"
  for i in $(seq 1 30); do
    kill -0 "$PID" 2>/dev/null || break
    sleep 1
  done
  if kill -0 "$PID" 2>/dev/null; then
    echo "[WARN] 정상 종료되지 않아 강제 종료합니다."
    kill -9 "$PID"
  fi
fi
rm -f "$PID_FILE"

# 2. jar 교체 (이전 버전 백업)
[ -f "$JAR" ] && mv "$JAR" "$JAR.bak"
mv "$NEW_JAR" "$JAR"

# 3. 애플리케이션 기동 (Jenkins SSH 세션이 끝나도 유지되도록 setsid + nohup)
echo "[INFO] 애플리케이션 기동: port=$APP_PORT"
setsid nohup java $JAVA_OPTS -jar "$JAR" --server.port="$APP_PORT" \
  > "$LOG_DIR/$APP_NAME.log" 2>&1 < /dev/null &
echo $! > "$PID_FILE"

# 4. 헬스 체크
for i in $(seq 1 30); do
  if curl -fs "http://localhost:$APP_PORT/actuator/health" | grep -q '"status":"UP"'; then
    echo "[INFO] 배포 성공 (PID=$(cat "$PID_FILE"))"
    exit 0
  fi
  sleep 2
done

echo "[ERROR] 헬스 체크 실패. 최근 로그:"
tail -n 50 "$LOG_DIR/$APP_NAME.log"
exit 1
