#!/bin/bash
# 由 docker-compose.yml 中的 rocketmq-init 服务执行：等待 Broker 注册到 NameServer，
# 再创建 ROCKETMQ_TOPICS 和 ROCKETMQ_GROUPS 中列出的 Topic 和消费者组。可重复执行，已存在的会被更新。
set -u

NAMESRV="${NAMESRV_ADDR:?缺少 NAMESRV_ADDR}"
CLUSTER="${ROCKETMQ_CLUSTER:-DefaultCluster}"

registered=false
for _ in $(seq 1 30); do
  if sh ./mqadmin clusterList -n "$NAMESRV" 2>/dev/null | grep -qw "$CLUSTER"; then
    registered=true
    break
  fi
  sleep 2
done
if [ "$registered" != true ]; then
  echo "Broker 未在 60 秒内注册到 $NAMESRV（集群 $CLUSTER）" >&2
  exit 1
fi

# mqadmin 出错时退出码仍为 0，因此通过输出中的 success 判断结果。
run() {
  out=$(sh ./mqadmin "$@" -n "$NAMESRV" -c "$CLUSTER" 2>&1)
  echo "$out"
  echo "$out" | grep -q "success"
}

status=0
for topic in ${ROCKETMQ_TOPICS:-}; do
  run updateTopic -t "$topic" || status=1
done
for group in ${ROCKETMQ_GROUPS:-}; do
  run updateSubGroup -g "$group" || status=1
done
exit $status
