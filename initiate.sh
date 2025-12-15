k3d cluster create wiki-cluster --port "8080:80@loadbalancer" --wait
apk add yq
image=$(yq '.fastapi.image_name' wiki-chart/values.yaml)
docker build -t $image wiki-service/
k3d image import $image -c wiki-cluster
helm install wiki-service wiki-chart/ --wait