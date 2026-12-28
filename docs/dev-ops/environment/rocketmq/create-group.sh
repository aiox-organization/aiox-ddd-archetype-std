# 手动创建消费者组 Group test-group（常用消费者组已由 docker-compose.yml 中的 rocketmq-init 自动创建），需在 environment 目录执行，可更换为你需要的名称
docker compose exec rocketmq sh mqadmin updateSubGroup -n rocketmq-namesrv:9876 -c DefaultCluster -g test-group
