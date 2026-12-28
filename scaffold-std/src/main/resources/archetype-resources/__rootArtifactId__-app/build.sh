
# 普通镜像构建，随系统版本构建 amd/arm
docker build -t aiox/${rootArtifactId}-app:${version} -f ./Dockerfile .

# 兼容 amd、arm 构建镜像
# docker buildx build --platform linux/amd64,linux/arm64 -t aiox/${rootArtifactId}-app:${version} -f ./Dockerfile . --push
