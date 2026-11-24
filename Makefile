# Atalhos do laboratório. Rode "make help" para ver tudo.
IMAGE ?= lab-app
TAG   ?= 1.0
CLUSTER ?= lab

.PHONY: help test build run size scan-sast scan-sca scan-secrets scan-iac scan-image sbom scan-all \
        kind-up kind-load k8s-apply k8s-status k8s-down tf-check git-lab

help: ## Lista os comandos
	@grep -E '^[a-zA-Z_-]+:.*?## ' $(MAKEFILE_LIST) | awk 'BEGIN{FS=":.*?## "}{printf "  \033[36m%-14s\033[0m %s\n",$$1,$$2}'

test: ## Roda os testes da app (cria um venv local)
	python3 -m venv .venv && .venv/bin/pip install -q -r app/requirements.txt pytest && .venv/bin/pytest -v app/

build: ## Build da imagem (lab-app:1.0)
	docker build -t $(IMAGE):$(TAG) .

run: ## Roda o container localmente na porta 8000
	docker run --rm -p 8000:8000 -e SECRET_KEY=dev-local $(IMAGE):$(TAG)

size: ## Mostra o tamanho das imagens
	docker images $(IMAGE)

scan-sast: ## SAST com Semgrep
	semgrep scan --config p/python --config p/flask app/

scan-sca: ## SCA (dependências) com Trivy
	trivy fs --scanners vuln --severity HIGH,CRITICAL app/

scan-secrets: ## Segredos no histórico do Git (gitleaks >= 8.19)
	gitleaks git -v .

scan-iac: ## Scan de Terraform e Kubernetes com Checkov
	checkov -d terraform/ -d k8s/ --compact

scan-image: ## Scan da imagem com Trivy
	trivy image --severity HIGH,CRITICAL $(IMAGE):$(TAG)

sbom: ## Gera SBOM CycloneDX da imagem
	trivy image --format cyclonedx --output sbom.cdx.json $(IMAGE):$(TAG) && echo "SBOM salvo em sbom.cdx.json"

scan-all: scan-sast scan-sca scan-secrets scan-iac ## Roda todos os scans de código

kind-up: ## Cria o cluster Kubernetes local (kind)
	kind create cluster --name $(CLUSTER)

kind-load: ## Carrega a imagem local dentro do cluster kind
	kind load docker-image $(IMAGE):$(TAG) --name $(CLUSTER)

k8s-apply: ## Aplica os manifests
	kubectl apply -f k8s/namespace.yaml && kubectl apply -f k8s/

k8s-status: ## Estado dos recursos no namespace lab
	kubectl get pods,svc,endpoints -n lab -o wide

k8s-down: ## Apaga o cluster kind
	kind delete cluster --name $(CLUSTER)

tf-check: ## fmt + validate + plan do Terraform (sem conta AWS)
	cd terraform && terraform init -backend=false -input=false && terraform fmt -check -diff && terraform validate && terraform plan

git-lab: ## Cria o repositório de treino de Git em /tmp/git-lab
	bash scripts/git-lab.sh
