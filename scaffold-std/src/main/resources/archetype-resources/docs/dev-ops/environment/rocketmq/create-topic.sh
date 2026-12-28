# 手动创建主题 Topic test-mq（常用 Topic 已由 docker-compose.yml 中的 rocketmq-init 自动创建），需在 environment 目录执行，可更换为你需要的名称
docker compose exec rocketmq sh mqadmin updateTopic -n rocketmq-namesrv:9876 -c DefaultCluster -t test-mq
