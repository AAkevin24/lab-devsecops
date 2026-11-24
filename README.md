# 🛡️ Laboratório DevSecOps: prática para entrevista

Laboratório prático que cobre os requisitos da vaga: CI/CD, GitHub Actions, Docker, Kubernetes, Terraform, AWS, DevSecOps (SAST, SCA, scan de imagens), diagnóstico de pipelines, Git e documentação.

**Como funciona:** o repositório vem **cheio de problemas plantados de propósito**: um Dockerfile inseguro, um pipeline quebrado, manifests do Kubernetes com defeito, Terraform inseguro e código vulnerável. Sua missão é **encontrar, entender e corrigir** cada um, como faria no trabalho.

- Tudo roda **no seu computador e de graça**. Só o Módulo 7 (opcional) usa uma conta AWS real.
- As respostas estão em `solucoes/` e no arquivo `solucoes/GABARITO.md`. **Tente primeiro sem olhar.**
- Cada módulo termina com **perguntas de entrevista**. Responda em voz alta, como se estivesse na entrevista.

---

## Sumário

| Módulo | Tema | Tempo estimado |
|---|---|---|
| 0 | Preparação do ambiente | 30–60 min |
| 1 | Git, branches, PR e proteção da main | 45 min |
| 2 | Docker: do Dockerfile ruim ao seguro | 45 min |
| 3 | DevSecOps local: SAST, SCA, secrets, imagem, SBOM | 1 h |
| 4 | GitHub Actions: diagnosticar e consertar o pipeline | 1 h |
| 5 | Kubernetes: troubleshooting em cadeia | 1 h |
| 6 | Terraform: IaC + scan de segurança | 45 min |
| 7 | (Opcional) AWS real: OIDC + ECR | 1 h |
| 8 | Padrões reutilizáveis e documentação | 45 min |
| 9 | Desafio final: explique o lab | 30 min |

---

## Estrutura

```
lab-devsecops/
├── app/                    # App Flask com vulnerabilidades propositais + testes
├── Dockerfile              # ❌ Dockerfile com más práticas
├── .github/workflows/
│   └── ci.yml              # ❌ Pipeline quebrado
├── k8s/                    # ❌ Manifests com defeitos em cadeia
├── terraform/              # ❌ Infra com falhas de segurança
├── scripts/git-lab.sh      # Gera um repositório de treino de Git
├── docs/                   # Templates de documentação (ADR e pipeline)
├── Makefile                # Atalhos: make help
└── solucoes/               # ✅ Versões corrigidas + GABARITO.md
```

---

## Módulo 0 – Preparação

### Ferramentas

> **Windows:** use o **WSL2** (Ubuntu) e o Docker Desktop com integração WSL ativada. Rode tudo dentro do terminal do Ubuntu.

| Ferramenta | Para quê | Instalação |
|---|---|---|
| Git | versionamento | já vem no Linux/macOS |
| Docker | containers | https://docs.docker.com/get-docker/ |
| kind | Kubernetes local dentro do Docker | https://kind.sigs.k8s.io/docs/user/quick-start/#installation |
| kubectl | CLI do Kubernetes | https://kubernetes.io/docs/tasks/tools/ |
| Terraform (≥ 1.10) | IaC | https://developer.hashicorp.com/terraform/install |
| Trivy | SCA, scan de imagem, SBOM, IaC | https://trivy.dev (procure "Installation") |
| Gitleaks | secret scanning | https://github.com/gitleaks/gitleaks#installing |
| Semgrep e Checkov | SAST e IaC scan | `pipx install semgrep` e `pipx install checkov` |
| GitHub CLI (opcional) | PRs pelo terminal | https://cli.github.com |
| act (opcional) | roda GitHub Actions localmente | https://github.com/nektos/act |

Confira:
```bash
git --version && docker --version && kind --version && kubectl version --client \
  && terraform version && trivy --version && gitleaks version && semgrep --version && checkov --version
```

### Subir o lab para o seu GitHub

1. Crie um repositório **público** vazio chamado `lab-devsecops`. Repositórios públicos têm GitHub Actions gratuito e recursos de segurança liberados.
2. Na pasta do lab:
```bash
git init -b main
git add .
git commit -m "chore: estado inicial do laboratório"
git remote add origin git@github.com:SEU-USUARIO/lab-devsecops.git
git push -u origin main
```
> ⚠️ A pasta `solucoes/` vai junto. Se quiser se desafiar de verdade, mova-a para fora do repositório antes do commit e consulte só quando travar.

3. Rode os testes uma vez: `make test`. **Um teste vai falhar de propósito** (`test_sql_injection...`). Você vai consertá-lo no Módulo 3.

---

## Módulo 1 – Git, branches, PR e proteção da main

**Objetivo:** dominar merge × rebase, conflitos, squash e proteção de branch.

### 1.1 Merge × rebase na prática
```bash
make git-lab              # cria /tmp/git-lab com duas branches divergentes
cd /tmp/git-lab
git log --oneline --graph --all
```

**Exercício A: rebase**
```bash
git checkout feature/timeout
git rebase main           # vai dar CONFLITO em config.txt
# abra config.txt, decida o valor final do timeout, apague os marcadores <<<<<<< ======= >>>>>>>
git add config.txt
git rebase --continue
git log --oneline --graph --all
```
Observe: o histórico ficou **linear** e os hashes dos seus commits **mudaram**.

**Exercício B: merge.** Rode `make git-lab` de novo (ele recria o repositório) e faça:
```bash
git checkout main
git merge feature/timeout     # resolva o conflito, git add, git commit
git log --oneline --graph --all
```
Compare o grafo com o do exercício A: agora existe um **commit de merge** com dois pais.

**Exercício C: limpar commits antes do PR.** Recrie o repositório e, na `feature/timeout`, rode `git rebase -i main`. Troque `pick` por `drop` no commit `wip: debug temporario` e por `squash` (ou `s`) para juntar os outros dois.

**Exercício D: desfazer com segurança.**
- `git revert <hash>` cria um commit que desfaz outro. É o jeito seguro em branch compartilhada.
- `git reset --hard <hash>` reescreve o histórico. Use só localmente.
- `git reflog` mostra tudo o que você fez e permite recuperar um rebase errado.

### 1.2 Proteger a main no seu repositório
No GitHub: **Settings → Rules → Rulesets → New branch ruleset** (ou *Branches → Add rule*), aplicado à `main`:
- [ ] Require a pull request before merging, com 1 aprovação
- [ ] Dismiss stale approvals when new commits are pushed
- [ ] Require status checks to pass (marque os jobs do CI depois do Módulo 4)
- [ ] Require conversation resolution
- [ ] Block force pushes
- [ ] Restrict deletions

Crie também o arquivo `.github/CODEOWNERS`:
```
# Mudanças no pipeline e na infra exigem revisão do dono
/.github/workflows/  @SEU-USUARIO
/terraform/          @SEU-USUARIO
```
> Em um repositório pessoal você não consegue aprovar o próprio PR. Para treinar, deixe "required approvals" em 0 ou convide um amigo como colaborador.

### 1.3 Fluxo de PR
```bash
git checkout -b fix/dockerfile-seguro
# ... faça as mudanças do Módulo 2 ...
git add Dockerfile .dockerignore
git commit -m "fix(docker): multi-stage, usuário não-root e sem segredos"
git push -u origin fix/dockerfile-seguro
gh pr create --fill        # ou abra o PR pela interface do GitHub
```
Use **um PR por módulo** daqui em diante. É o fluxo real de trabalho.

**🎤 Perguntas de entrevista**
1. Quando você usaria rebase e quando usaria merge? Qual é a regra de ouro do rebase?
2. Qual a diferença entre `git revert` e `git reset`?
3. O que é `--force-with-lease` e por que é melhor que `--force`?
4. O que você olha em um code review de um PR que altera o pipeline?

---

## Módulo 2 – Docker: do Dockerfile ruim ao seguro

**Objetivo:** identificar más práticas e escrever um Dockerfile enxuto e seguro.

### 2.1 Build da versão ruim
```bash
docker build -t lab-app:ruim .
docker images lab-app                         # anote o tamanho
docker run --rm lab-app:ruim whoami           # quem é o usuário?
docker history lab-app:ruim                   # veja as camadas
docker run --rm lab-app:ruim env | grep -i -E "secret|password"   # 😱
docker run --rm lab-app:ruim ls -la /app      # o que foi copiado para dentro?
```

### 2.2 Encontre os problemas
Liste **todos** os problemas do `Dockerfile` antes de corrigir. Há **pelo menos 9**. Dica: pense em tamanho, cache, reprodutibilidade, segredos, usuário, superfície de ataque e o que foi copiado.

### 2.3 Corrija
Reescreva o `Dockerfile` e crie um `.dockerignore`. Requisitos:
- multi-stage build;
- imagem base **fixada** (nada de `latest`), em versão `-slim`;
- **nenhum segredo** na imagem (`SECRET_KEY` entra em tempo de execução com `-e`);
- usuário **não-root** com UID numérico (ex.: `10001`);
- rodar com **gunicorn** na porta **8000**: `gunicorn --bind 0.0.0.0:8000 app:app`;
- `HEALTHCHECK` configurado.

```bash
docker build -t lab-app:1.0 .
docker images lab-app                     # compare os tamanhos
docker run --rm lab-app:1.0 id            # deve mostrar uid=10001
docker run --rm -p 8000:8000 -e SECRET_KEY=dev lab-app:1.0
# em outro terminal:
curl localhost:8000/health
curl "localhost:8000/users?name=ana"
```

**Teste do erro proposital:** rode **sem** a `SECRET_KEY`:
```bash
docker run --rm lab-app:1.0 ; echo "exit code: $?"
```
Leia o erro. Você vai reencontrá-lo no Kubernetes.

**✅ Critério de pronto:** imagem bem menor que a `ruim`, roda como não-root, `docker history` sem segredos.

**🎤 Perguntas de entrevista**
1. Container × VM: o que um container compartilha com o host?
2. Por que apagar um arquivo em um `RUN` posterior não diminui a imagem?
3. Como passar um segredo **durante o build** sem que ele fique na imagem? (pesquise `--mount=type=secret`)
4. Alpine × slim × distroless: prós e contras.

---

## Módulo 3 – DevSecOps local: SAST, SCA, secrets, imagem e SBOM

**Objetivo:** rodar cada tipo de scan, **interpretar os resultados** e corrigir.

### 3.1 SAST: o código que você escreveu
```bash
make scan-sast        # semgrep scan --config p/python --config p/flask app/
```
Para cada achado, responda: **é real ou falso positivo? Qual o impacto? Como corrigir?**

Agora **prove** a vulnerabilidade de SQL injection com a app rodando (pela imagem `lab-app:1.0`):
```bash
curl "localhost:8000/users?name=ana"                # 1 usuário
curl "localhost:8000/users?name=x'%20OR%20'1'='1"   # todos os usuários 😱
```
Corrija o `app/app.py` usando **query parametrizada**, remova o `debug=True` e rode `make test`. O teste que falhava deve passar.

### 3.2 Secret scanning
```bash
make scan-secrets     # gitleaks no código e no histórico do Git
```
- Remova a chave do `app/app.py` (leia de variável de ambiente).
- Rode o gitleaks de novo. **Ele continua achando a chave?** Por quê? (Pense no histórico do Git.)
- Qual é o **primeiro** passo correto quando um segredo vaza? (Resposta no gabarito.)

### 3.3 SCA: dependências
```bash
make scan-sca         # trivy fs --scanners vuln --severity HIGH,CRITICAL app/
```
- Quais pacotes têm CVEs? Qual versão corrige (coluna *Fixed Version*)?
- Atualize o `app/requirements.txt`, rode `make test` e `make scan-sca` de novo.

### 3.4 Scan de imagem e SBOM
```bash
docker build -t lab-app:1.0 .
trivy image --severity HIGH,CRITICAL lab-app:ruim | tail -20
trivy image --severity HIGH,CRITICAL lab-app:1.0  | tail -20
make sbom                                # gera sbom.cdx.json
trivy sbom sbom.cdx.json                 # escaneia a partir do SBOM
```
Compare a quantidade de vulnerabilidades entre `ruim` e `1.0`. Por que a base `-slim` ajuda?

Teste também a flag `--ignore-unfixed`: o que ela muda e por que é útil num *gate*?

**✅ Critério de pronto:** Semgrep sem achados, testes passando, gitleaks limpo no código atual e SCA sem HIGH/CRITICAL corrigíveis.

**🎤 Perguntas de entrevista**
1. SAST × SCA × DAST: o que é cada um e em que etapa do pipeline entra?
2. O scanner apontou 200 vulnerabilidades. Como você prioriza?
3. Como tratar um falso positivo sem desligar a ferramenta?
4. O que é SBOM e como ele ajudaria num caso como o Log4Shell?

---

## Módulo 4 – GitHub Actions: diagnosticar e consertar o pipeline

**Objetivo:** ler logs, diagnosticar falhas e construir um pipeline DevSecOps com gates.

### 4.1 Diagnóstico
O arquivo `.github/workflows/ci.yml` tem **pelo menos 8 problemas**: alguns impedem a execução, outros são falhas de segurança.

1. Abra a aba **Actions** do seu repositório e veja o que aconteceu no push.
2. Leia o YAML com calma. Alguns erros **não aparecem como erro**: o pipeline "funciona", mas está errado ou inseguro.
3. Anote cada problema e sua causa **antes** de corrigir.

> **Dica 1:** o que o YAML entende quando você escreve `3.10` sem aspas?
> **Dica 2:** cada job roda em uma máquina nova e vazia. O que o job `build` precisa ter antes de rodar `docker build`?
> **Dica 3:** um scan que nunca quebra o build serve para quê?

### 4.2 Construa o pipeline DevSecOps
Corrija o `ci.yml` e evolua-o para ter:
- `permissions:` mínimas no topo (`contents: read`);
- jobs **em paralelo**: testes, SAST (Semgrep), SCA (Trivy fs), secrets (Gitleaks), IaC (Checkov);
- um job `build` que só roda se **todos** passarem (`needs: [...]`), faz o build da imagem com tag `${{ github.sha }}`, escaneia a imagem **quebrando em CRITICAL/HIGH** e gera o SBOM como artifact;
- publicação no GHCR **só na main**, com `packages: write` **apenas nesse job**.

Faça isso por PR. Veja o pipeline **falhar** por causa das vulnerabilidades que você ainda não corrigiu e depois **passar**. Esse é o *gate* funcionando.

Depois, volte ao Módulo 1.2 e marque os jobs como **required status checks**.

### 4.3 Exercícios de diagnóstico extra
Simule cada falha num PR, veja o log e explique a causa:
1. Troque `python-version: "3.12"` por `"3.99"`.
2. Remova o `actions/checkout` de um job.
3. Adicione `requests==2.19.0` ao requirements (CVE antiga) e veja o SCA quebrar.
4. Remova `packages: write` do job de push.
5. Use **Re-run jobs → Enable debug logging** e veja o log detalhado.

**✅ Critério de pronto:** pipeline verde, gates quebrando quando deveriam e a main protegida pelos checks.

**🎤 Perguntas de entrevista**
1. Workflow, job, step, runner e action: o que é cada um?
2. Como passar um arquivo de um job para outro?
3. O pipeline funcionava ontem e hoje falha sem mudança no código. Por onde você começa?
4. Por que fixar actions por SHA? O que é o `GITHUB_TOKEN` e como limitar suas permissões?

---

## Módulo 5 – Kubernetes: troubleshooting em cadeia

**Objetivo:** diagnosticar Pods com problema usando `get`, `describe`, `logs` e `events`.

Os manifests em `k8s/` têm **7 defeitos que aparecem um de cada vez**. Corrija um e o próximo se revela, como na vida real.

### 5.1 Subir o cluster
```bash
make kind-up                         # cria o cluster "lab"
docker build -t lab-app:1.0 .        # use a imagem do seu Dockerfile corrigido
make kind-load                       # carrega a imagem DENTRO do cluster
make k8s-apply
make k8s-status
```

### 5.2 Kit de diagnóstico (use sempre nesta ordem)
```bash
kubectl get pods -n lab                                        # STATUS e RESTARTS
kubectl describe pod <pod> -n lab                              # Events, Last State, Exit Code, Reason
kubectl logs <pod> -n lab                                      # log atual
kubectl logs <pod> -n lab --previous                           # log do container que MORREU
kubectl get events -n lab --sort-by=.lastTimestamp
kubectl get endpoints -n lab                                   # o Service encontrou os Pods?
```
Depois de editar um YAML: `kubectl apply -f k8s/` e observe com `kubectl get pods -n lab -w`.

### 5.3 A cadeia de problemas
Para **cada** estado que aparecer, anote: **status → comando que revelou a causa → causa → correção.**

Estados que você deve encontrar no caminho (a ordem de alguns pode variar):
`ErrImagePull/ImagePullBackOff` → `CreateContainerConfigError` → `CrashLoopBackOff` (erro da app) → `OOMKilled` → restarts por **liveness probe** → Pods `Running`, mas o Service **sem endpoints** → Service apontando para a **porta errada**.

> **Dica:** o Secret não está no repositório **de propósito** (segredo não vai para o Git). Crie-o assim:
> ```bash
> kubectl create secret generic app-secret -n lab --from-literal=secret-key="$(openssl rand -hex 32)"
> ```

### 5.4 Teste final
```bash
kubectl port-forward -n lab svc/lab-app 8080:80
curl localhost:8080/health
```

### 5.5 Rolling update e rollback
```bash
docker build -t lab-app:1.1 . && kind load docker-image lab-app:1.1 --name lab
kubectl set image deployment/lab-app app=lab-app:1.1 -n lab
kubectl rollout status deployment/lab-app -n lab
kubectl rollout history deployment/lab-app -n lab
kubectl rollout undo deployment/lab-app -n lab
```
Agora faça um deploy com uma tag que **não existe** (`lab-app:9.9`). O que acontece com os Pods antigos? Por que a aplicação continua no ar?

### 5.6 Hardening
Adicione ao Deployment: `securityContext` (runAsNonRoot, readOnlyRootFilesystem, allowPrivilegeEscalation: false, drop ALL capabilities), um volume `emptyDir` em `/tmp` e uma NetworkPolicy. Rode `checkov -d k8s/` antes e depois.

**✅ Critério de pronto:** 2 Pods `Running`/`Ready`, `curl` funcionando pelo Service e Checkov sem falhas (ou com exceções justificadas).

Limpeza: `make k8s-down`

**🎤 Perguntas de entrevista**
1. Pod × Deployment × Service × Ingress.
2. CrashLoopBackOff: como você investiga? Para que serve o `--previous`?
3. Readiness × liveness probe: o que acontece quando cada uma falha?
4. Requests × limits: o que acontece quando o container passa do limite de memória? E do de CPU?
5. Exit code 137: o que significa?

---

## Módulo 6 – Terraform: IaC + scan de segurança

**Objetivo:** usar o fluxo do Terraform e encontrar falhas de segurança **antes** do apply.

### 6.1 Fluxo básico (sem conta AWS)
O provider está configurado com credenciais falsas: dá para rodar `init`, `validate` e `plan` sem AWS.
```bash
cd terraform
terraform init -backend=false
terraform fmt -check -diff     # formatação
terraform validate             # sintaxe e referências
terraform plan                 # o que SERIA criado
```
> Se o `plan` falhar tentando falar com a AWS por causa da sua rede, tudo bem: o foco aqui é `validate` e o scan.

### 6.2 Scan de IaC
```bash
checkov -d terraform/ --compact
trivy config terraform/
```
Leia cada achado e classifique: **crítico** (bucket público, SSH aberto para a internet, IAM `*`), **importante** (criptografia, versionamento) ou **aceitável no lab** (replicação entre regiões, logging).

### 6.3 Corrija
- Bucket: bloqueio de acesso público, versionamento e criptografia com KMS.
- Security group: nada de `0.0.0.0/0` na entrada; use uma variável `admin_cidr`.
- IAM: least privilege, com só as ações de push no ECR, restritas ao ARN do repositório.
- ECR: tags imutáveis e scan on push.
- Para achados que você **aceita** conscientemente, use `#checkov:skip=ID:justificativa`.

Rode o Checkov até zerar (ou ficar só com exceções justificadas).

### 6.4 State remoto (leitura e reflexão)
Leia o `terraform/backend.tf.example` e responda:
- Por que o state não pode ficar no Git?
- Que dados sensíveis o state guarda?
- Para que servem o versionamento do bucket e o `use_lockfile`?

### 6.5 (Opcional) Apply de verdade
- **LocalStack** (emula a AWS no Docker; confira em localstack.cloud se a sua versão exige conta gratuita): `docker run -d -p 4566:4566 localstack/localstack`. Depois adicione um bloco `endpoints { s3 = "http://localhost:4566" ... }` ao provider.
- **AWS real:** veja o Módulo 7.

**🎤 Perguntas de entrevista**
1. O que é o state? Onde armazená-lo em um time e como protegê-lo?
2. `plan` × `apply`. O que é drift e como detectá-lo?
3. Como você revisaria um PR de Terraform? Que ferramentas rodaria no pipeline?
4. Por que separar o state por ambiente e por componente?

---

## Módulo 7 – (Opcional) AWS real: OIDC + ECR

> ⚠️ **Custos:** uma chave KMS custa cerca de US$ 1/mês, e o ECR cobra pelo armazenamento. **Destrua tudo ao terminar** (`terraform destroy`). Use uma conta pessoal com alerta de billing configurado e **nunca** a conta root no dia a dia.

**Objetivo:** fazer o GitHub Actions publicar no ECR **sem nenhuma access key guardada**.

1. Configure o AWS CLI com um usuário/SSO **seu** (não root): `aws sts get-caller-identity`.
2. Use os arquivos de `solucoes/terraform/` (incluindo o `oidc.tf`). Remova do `providers.tf` as credenciais falsas e as flags `skip_*`.
3. Ajuste `github_repo` para `SEU-USUARIO/lab-devsecops`.
4. `terraform init && terraform plan && terraform apply`
5. Copie o output `github_actions_role_arn`.
6. No `ci.yml`, descomente o job `push-ecr` (veja `solucoes/.github/workflows/ci.yml`), coloque o ARN e complete os steps de build/tag/push para o ECR.
7. Faça merge na main e veja o push funcionar.
8. **Teste a segurança:** crie uma branch `teste-oidc` e tente rodar o job de push a partir dela. Ele deve **falhar** no `AssumeRoleWithWebIdentity`. Por quê? (Releia a condição `sub` da trust policy.)
9. No console, veja em **ECR → imagem → Vulnerabilities** o resultado do scan on push.
10. `terraform destroy`

**🎤 Perguntas de entrevista**
1. User × group × role × policy.
2. Por que OIDC é melhor que access keys no pipeline? Como restringir qual repositório e qual branch podem assumir a role?
3. O que é trust policy × permission policy?
4. O que o CloudTrail registraria nesse fluxo?

---

## Módulo 8 – Padrões reutilizáveis e documentação

**Cenário:** a empresa tem 30 repositórios com pipelines copiados e colados, todos um pouco diferentes.

### 8.1 Reusable workflow
1. Crie `.github/workflows/reusable-python-ci.yml` com `on: workflow_call`, recebendo `inputs` (versão do Python, diretório, severidade do gate).
2. Transforme o seu `ci.yml` em um "consumidor" que só chama o reutilizável.
3. Bônus: crie um **segundo repositório** que chame o workflow do primeiro (`uses: SEU-USUARIO/lab-devsecops/.github/workflows/reusable-python-ci.yml@v1`). Crie a tag `v1` e entenda por que versionar o template é importante.

Referência: `solucoes/.github/workflows/reusable-python-ci.yml` e `ci-usando-reusable.yml`.

> Pesquise também: **composite actions** (reutilizar *steps*) × **reusable workflows** (reutilizar *jobs*). Qual a diferença?

### 8.2 Documentação
1. Preencha `docs/PIPELINE-template.md` para o seu pipeline reutilizável. Teste: alguém conseguiria adotá-lo **sem falar com você**?
2. Escreva um ADR com `docs/ADR-template.md`: **"ADR-0001: Uso de OIDC em vez de access keys no CI"** ou **"ADR-0002: Política de gate de vulnerabilidades"**.
3. Escreva uma seção de **Troubleshooting** com os erros que você encontrou nos Módulos 4 e 5. Esse é o tipo de documentação mais útil para outros times.

**🎤 Pergunta de entrevista**
- Como você padronizaria pipelines de 30 repositórios e como documentaria a solução? Como faria os times **adotarem** o padrão?

---

## Módulo 9 – Desafio final

Sem olhar nada, desenhe num papel (ou num quadro) o **fluxo completo** do que você construiu e explique em voz alta, em até 5 minutos:

```
dev cria branch → commit → PR → [testes | SAST | SCA | secrets | IaC] → build →
scan da imagem + SBOM → aprovação/merge → push da imagem (OIDC) → deploy no K8s →
probes / rollout / rollback
```

Para cada etapa, responda: **o que roda, que ferramenta, o que quebra o build e por quê.**

Se conseguir explicar isso com segurança, você está muito bem preparado para a entrevista. 🚀

---

### Checklist geral
- [ ] M1: rebase com conflito resolvido; main protegida; CODEOWNERS criado
- [ ] M2: Dockerfile multi-stage, não-root, sem segredos; imagem menor
- [ ] M3: SQLi corrigido; testes passando; dependências atualizadas; SBOM gerado
- [ ] M4: pipeline com gates funcionando; checks obrigatórios na main
- [ ] M5: cadeia de 7 defeitos resolvida; rollout/rollback testados
- [ ] M6: Checkov zerado ou com exceções justificadas
- [ ] M7: (opcional) push no ECR via OIDC; branch não autorizada bloqueada; recursos destruídos
- [ ] M8: reusable workflow + documentação + ADR
- [ ] M9: fluxo explicado em voz alta em 5 minutos
