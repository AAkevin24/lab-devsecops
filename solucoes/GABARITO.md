# 🔑 Gabarito do laboratório

> Consulte só depois de tentar. Os arquivos corrigidos estão nesta pasta (`solucoes/`) com a mesma estrutura do repositório.

---

## Módulo 1 – Git

**Exercício A (rebase):** depois de resolver o conflito, o grafo fica linear: `main` → seus 3 commits com **novos hashes**. Se a branch já estivesse no remoto, seria preciso `git push --force-with-lease`.

**Exercício B (merge):** surge um commit de merge com dois pais. Nenhum hash antigo muda.

**Exercício C (rebase interativo):**
```
pick   d0453e5 feat: aumenta timeout para 60
squash 462f31e feat: adiciona retries
drop   d293d0d wip: debug temporario
```

**Perguntas**
1. Rebase na **sua branch local**, para atualizá-la e limpar o histórico antes do PR. Merge (ou squash) para integrar na main. **Regra de ouro:** nunca rebase em branch compartilhada, porque reescreve um histórico que outras pessoas já têm.
2. `revert` cria um commit novo que desfaz outro (seguro, não reescreve nada). `reset` move a branch para outro commit e pode descartar commits (reescreve o histórico).
3. `--force-with-lease` só sobrescreve o remoto se ele ainda estiver como você o viu no último fetch. Não apaga, sem querer, o trabalho que outra pessoa enviou nesse intervalo.
4. Permissões (`permissions:`, `secrets`), actions de terceiros (fixadas por SHA?), comandos que expõem segredos, gatilhos perigosos (`pull_request_target` com checkout do código do PR), gates desligados (`exit-code: 0`, `continue-on-error: true`).

---

## Módulo 2 – Docker

**Problemas do Dockerfile original:**

| # | Problema | Por que é ruim | Correção |
|---|---|---|---|
| 1 | `FROM python:latest` | Não reprodutível; imagem completa com centenas de MB e muitas CVEs | `python:3.12-slim`, idealmente fixada por digest |
| 2 | `ADD . /app` | `ADD` baixa URLs e extrai tar automaticamente; copia tudo | `COPY`, só o necessário |
| 3 | Sem `.dockerignore` | `.git`, Terraform, `.env` e outros vão para dentro da imagem | Criar `.dockerignore` |
| 4 | `ENV SECRET_KEY=...` e `ENV DB_PASSWORD=...` | Segredo gravado nas camadas; visível com `docker history` e `docker inspect`, e com `env` dentro do container | Injetar em runtime (`-e`, Secret do K8s, Secrets Manager) |
| 5 | `apt-get update` e `install` em `RUN` separados | O cache do `update` fica velho e o install falha ou pega pacotes antigos | Um único `RUN` com `&&` |
| 6 | `curl vim wget net-tools` | Ferramentas desnecessárias aumentam a superfície de ataque e ajudam um invasor | Não instalar |
| 7 | Sem limpeza do cache (apt/pip) | Imagem maior | `rm -rf /var/lib/apt/lists/*`, `pip --no-cache-dir` |
| 8 | Roda como **root** | Se a app for comprometida, o invasor é root no container, o que facilita um escape | `USER 10001` |
| 9 | `python app/app.py` (servidor de dev com `debug=True`) | O servidor do Flask não é para produção; o debug expõe um console que executa código | `gunicorn` |
| 10 | Sem multi-stage | Ferramentas de build vão para a imagem final | Estágio `builder` + estágio final |
| 11 | Código copiado antes de instalar as dependências | Qualquer mudança no código invalida o cache do `pip install` | Copiar o `requirements.txt` primeiro |
| 12 | Sem `HEALTHCHECK` | O orquestrador não sabe se a app está saudável | `HEALTHCHECK` |

Solução: `solucoes/Dockerfile` + `solucoes/.dockerignore`.

**Teste sem `SECRET_KEY`:** o gunicorn mostra o `RuntimeError: ... SECRET_KEY não definida`, encerra com `Reason: Worker failed to boot` e o **exit code é 3**.

**Perguntas**
1. Container é um processo isolado por **namespaces** e limitado por **cgroups**, e **compartilha o kernel** do host. Uma VM tem kernel próprio.
2. Cada instrução cria uma camada imutável. Apagar depois só "esconde" o arquivo numa camada nova; ele continua ocupando espaço na anterior (e pode ser extraído, o que vale também para segredos!).
3. `RUN --mount=type=secret,id=npmrc ...` com `docker build --secret id=npmrc,src=.npmrc`. O segredo fica disponível só durante aquele `RUN` e não é gravado em camada.
4. **Alpine:** muito pequena, mas usa musl (incompatibilidades, por exemplo com wheels do Python). **Slim:** Debian reduzido, com glibc; equilíbrio. **Distroless:** sem shell nem gerenciador de pacotes; mínima superfície de ataque, porém debug mais difícil.

---

## Módulo 3 – DevSecOps local

**SAST (Semgrep), achados esperados no `app/app.py` original:**
- `tainted-sql-string` / `formatted-sql-query`: **SQL injection** (real). A entrada do usuário é concatenada na query.
- `debug-enabled`: `debug=True` (real). O console do Werkzeug permite executar código remotamente.
- `avoid_app_run_with_bad_host`: `host="0.0.0.0"` no servidor de dev (real, mas de baixo risco aqui).

**Prova do SQLi:** `name=x' OR '1'='1` vira `WHERE name = 'x' OR '1'='1'`, que é sempre verdadeiro, então todos os usuários são retornados.
**Correção:** `conn.execute("... WHERE name = ?", (name,))`. Veja `solucoes/app/app.py`.

**Secrets (Gitleaks):** deve encontrar o `PAYMENT_API_KEY` e o `SECRET_KEY` do Dockerfile. Segredos com pouca aleatoriedade, como a `DB_PASSWORD`, podem escapar: **ferramenta não substitui revisão**.
- **Por que continua achando depois de remover?** Porque o segredo **continua no histórico do Git**. `gitleaks git` analisa todos os commits.
- **Primeiro passo quando um segredo vaza:** **revogar/rotacionar a credencial imediatamente.** Limpar o histórico (`git filter-repo`, BFG) vem depois e não basta sozinho, porque o segredo pode já ter sido clonado, estar em forks, em cache ou em logs.
- Prevenção: gitleaks em **pre-commit** + **push protection** do GitHub.

**SCA (Trivy), dependências vulneráveis no requirements original (exemplos):**
- `Werkzeug 2.2.2`: várias CVEs, incluindo DoS no parser multipart e problemas no debugger.
- `Flask 2.2.2`: CVE-2023-30861 (vazamento de cookie de sessão via cache).
- `Jinja2 3.1.2`: CVEs de XSS e sandbox breakout.
- `requests 2.28.1`: CVE-2023-32681 (vazamento do header Proxy-Authorization).
- `gunicorn 21.2.0`: CVEs de HTTP request smuggling.
> Os números exatos mudam com o tempo, porque o banco de CVEs é atualizado todo dia. É exatamente o cenário "o pipeline quebrou sem mudar o código".

Correção: `solucoes/app/requirements.txt`.

**Imagem:** `lab-app:ruim` (base completa) tende a ter **centenas** de CVEs no sistema operacional; a `-slim` tem bem menos, porque tem menos pacotes. `--ignore-unfixed` esconde CVEs **sem correção disponível**. No gate, isso evita bloquear o time por algo que ele não consegue resolver; essas CVEs são acompanhadas à parte.

**Perguntas**
1. **SAST:** código-fonte, sem executar, no PR. **SCA:** dependências de terceiros, no PR e de forma contínua. **DAST:** app rodando, atacada de fora, em staging.
2. Priorize por: severidade (CVSS) **+ explorabilidade** (EPSS, presença no catálogo **CISA KEV**) **+ alcance** (o pacote é usado em runtime? está exposto à internet?) **+ existência de correção**. Comece por CRITICAL/HIGH exploráveis e com fix.
3. Triagem → exceção documentada e com prazo (`.trivyignore`, `# nosemgrep`, `#checkov:skip=`) e justificativa revisada em PR. Nunca desligar a ferramenta inteira.
4. Inventário dos componentes. Diante de uma nova CVE (como no Log4Shell), você consulta os SBOMs e sabe em minutos quais imagens são afetadas.

---

## Módulo 4 – GitHub Actions

**Problemas do `ci.yml` quebrado:**

| # | Problema | Efeito | Correção |
|---|---|---|---|
| 1 | `branch: [main]` | Chave inválida (o correto é `branches`) | `branches: [main]` |
| 2 | `actions/setup-python` sem versão | Erro: a action precisa de uma ref | `actions/setup-python@v5` (de preferência pelo SHA) |
| 3 | `python-version: 3.10` sem aspas | O YAML lê como número **3.1**: instala Python 3.1 ou falha | `"3.12"` entre aspas |
| 4 | `depends: test` | Chave inexistente | `needs: test` |
| 5 | Job `build` sem `actions/checkout` | Runner vazio: o `docker build` não encontra o Dockerfile | Adicionar o checkout |
| 6 | `echo ${{ secrets.AWS_SECRET_ACCESS_KEY }}` | O GitHub mascara, mas é má prática (o mascaramento falha com transformações, como base64) e indica uso de **chave de longa duração** | Remover; usar **OIDC** |
| 7 | `trivy-action@master` | Branch móvel: risco de supply chain | Fixar versão, idealmente pelo SHA |
| 8 | `exit-code: "0"` | O scan **nunca quebra** o build; o gate é decorativo | `exit-code: "1"` |
| 9 | Sem `permissions:` | O `GITHUB_TOKEN` usa as permissões padrão, que podem ser amplas | `permissions: contents: read` |
| 10 | Tag `latest` | Não rastreável; impossível saber o que está em produção | Tag `${{ github.sha }}` |

Solução completa: `solucoes/.github/workflows/ci.yml`.

**Exercícios extra (4.3):**
1. `3.99`: o setup-python falha com "version not found".
2. Sem checkout: "No such file or directory" ou "requirements.txt not found".
3. CVE antiga: o job `sca` falha com a tabela de CVEs e `exit code 1`.
4. Sem `packages: write`: o push falha com `denied: permission_denied` / `403`.

**Perguntas**
1. **Workflow:** o arquivo YAML. **Job:** um conjunto de steps que roda num runner. **Step:** um comando (`run`) ou uma action (`uses`). **Runner:** a máquina. **Action:** um componente reutilizável.
2. `actions/upload-artifact` / `download-artifact`, ou `outputs` para valores pequenos.
3. Se o código não mudou, algo no ambiente mudou. Comparar a última execução de sucesso com a falha (versões, runner, digest), rodar com debug, verificar credenciais/permissões/CVEs novas/serviços externos.
4. Uma tag pode ser movida para código malicioso, como no ataque ao `tj-actions/changed-files` em 2025; o SHA é imutável. O `GITHUB_TOKEN` é um token temporário por execução; limite-o com `permissions:` no topo e amplie só no job que precisa.

---

## Módulo 5 – Kubernetes

| # | Status observado | Comando que revela | Causa | Correção |
|---|---|---|---|---|
| 1 | `ErrImagePull` / `ImagePullBackOff` | `describe pod` → Events: *pull access denied / not found* | Tag `latest` não existe no cluster e `imagePullPolicy: Always` força o download de um registry | `image: lab-app:1.0` + `imagePullPolicy: IfNotPresent` |
| 2 | `CreateContainerConfigError` | `describe pod` → *secret "app-secret" not found* | O Secret não existe | `kubectl create secret generic app-secret ...` |
| 3 | `CrashLoopBackOff` (exit code 3) | `logs --previous` → *SECRET_KEY não definida* | Variável com nome errado (`SECRETKEY`) | `name: SECRET_KEY` |
| 4 | `OOMKilled` (exit code **137**) | `describe pod` → *Last State: Terminated, Reason: OOMKilled* | Limite de 16Mi; Python + gunicorn precisam de mais | `limits.memory: 128Mi` |
| 5 | Restarts contínuos com o Pod "funcionando" | `describe pod` → *Liveness probe failed: HTTP probe failed with statuscode: 404* | A liveness aponta para `/healthz`, que não existe | `path: /health` |
| 6 | Pods `Running`, mas o Service não responde | `kubectl get endpoints -n lab` → `<none>` | Selector `app: lab-api` ≠ label `app: lab-app` | Corrigir o selector |
| 7 | Endpoints ok, mas *connection refused* | `port-forward` falha; o endpoint mostra a porta 5000 | `targetPort: 5000`, mas o gunicorn escuta na 8000 | `targetPort: 8000` |

> Se a ordem 3 ↔ 4 aparecer invertida no seu computador, é normal: depende de quanto de memória o Python usa antes de dar o erro.

**Rollout com tag inexistente (5.5):** os novos Pods ficam em `ImagePullBackOff`, mas o **rolling update** (com `maxUnavailable`) não derruba os Pods antigos enquanto os novos não ficarem *Ready*. A aplicação continua no ar. Resolva com `kubectl rollout undo`.

**Perguntas**
1. **Pod:** executa um ou mais containers, efêmero. **Deployment:** estado desejado, ReplicaSet, rolling update/rollback. **Service:** IP e DNS estáveis + load balancing via labels. **Ingress:** roteamento HTTP externo (host/path) para os Services.
2. `get` → `describe` (Events, Exit Code, Reason) → `logs --previous` (o log do container que morreu; sem isso você vê o log do container recém-iniciado, muitas vezes vazio).
3. **Readiness falhou:** o Pod sai dos endpoints do Service (para de receber tráfego), mas **não é reiniciado**. **Liveness falhou:** o kubelet **mata e reinicia** o container.
4. **Request:** o que o scheduler reserva. **Limit:** o teto. Passou do limite de **memória**, o container é morto (OOMKilled). Passou do de **CPU**, ele sofre **throttling** (fica lento), mas não morre.
5. 137 = 128 + 9 (SIGKILL), geralmente OOMKilled. 143 = 128 + 15 (SIGTERM).

---

## Módulo 6 – Terraform

**Achados críticos:** bucket sem bloqueio de acesso público; SG com SSH (22) e todas as portas abertas para `0.0.0.0/0`; IAM com `Action: "*"` e `Resource: "*"` (administrador total). **Importantes:** S3 sem versionamento e sem criptografia KMS; ECR com tags mutáveis e sem scan on push. **Aceitáveis no lab** (com skip justificado): replicação entre regiões, access logging, notificações de evento, lifecycle.

Solução: `solucoes/terraform/main.tf`. O Checkov fica com **0 falhas e 6 exceções justificadas**.

**6.4**
- O state guarda IDs reais e **dados sensíveis em texto puro** (senhas, outputs). No Git, ele vaza e gera conflitos.
- **Versionamento** permite recuperar um state corrompido ou apagado. **`use_lockfile`** impede dois `apply` simultâneos (lock nativo no S3, Terraform ≥ 1.10; antes era via DynamoDB).

**Perguntas**
1. É o mapeamento código ↔ recursos reais. Fica no S3 com criptografia, versionamento, bloqueio público, IAM restrito e lock.
2. O `plan` mostra a diferença; o `apply` executa. **Drift** é quando alguém altera algo fora do Terraform; o `plan` (com refresh) mostra. É possível agendar um `plan` diário no CI para detectar drift.
3. Rodar `fmt -check`, `validate`, **Checkov/Trivy config** e `plan` no PR, com o plan postado como comentário; o `apply` do plano aprovado só após o merge. Revisar com atenção destruições (`-/+ destroy and then create`) e mudanças em IAM e rede.
4. Reduz o **blast radius** (um erro afeta menos recursos), deixa o plan mais rápido e permite permissões diferentes por ambiente.

---

## Módulo 7 – AWS + OIDC

**Por que a branch `teste-oidc` falha:** o token OIDC dessa execução tem `sub = repo:SEU-USUARIO/lab-devsecops:ref:refs/heads/teste-oidc`, e a trust policy só aceita `...:ref:refs/heads/main`. O STS nega o `AssumeRoleWithWebIdentity`. **É o least privilege aplicado à identidade do pipeline.**

**Perguntas**
1. **User:** identidade permanente (senha/access keys). **Group:** conjunto de users. **Role:** identidade assumida temporariamente via STS, sem credencial fixa. **Policy:** JSON de permissões (Effect, Action, Resource, Condition).
2. Sem segredo guardado, sem rotação manual, credenciais de cerca de 1h; a condição `sub` restringe repositório, branch ou environment.
3. **Trust policy:** QUEM pode assumir a role. **Permission policy:** O QUE a role pode fazer.
4. Eventos `AssumeRoleWithWebIdentity` (com o repositório no contexto), `GetAuthorizationToken`, `PutImage` etc., com o nome da sessão da role.

---

## Módulo 8 – Padronização e documentação

**Resposta modelo para a pergunta dos 30 repositórios:**
1. **Levantamento:** o que os pipelines têm em comum e o que é realmente específico de cada um.
2. **Repositório central de templates** com *reusable workflows* (jobs inteiros) e *composite actions* (steps comuns), **versionados com tags** (`v1`, `v1.2.0`) e changelog.
3. Os repositórios consomem com poucas linhas, passando `inputs`. A segurança (SAST, SCA, secrets, scan de imagem) vem **por padrão** no template.
4. **Adoção gradual:** um piloto com 2 ou 3 times → ajustes → migração com PRs automatizados. Renovate/Dependabot atualizam a versão do template.
5. **Governança:** CODEOWNERS no repositório de templates, testes do próprio template e, opcionalmente, **required workflows/rulesets** da organização para garantir os scans obrigatórios.
6. **Documentação:** README com quick start, tabela de inputs, gates, como pedir exceção, troubleshooting dos erros comuns, ADRs registrando as decisões e um canal de suporte.

**Composite action × reusable workflow:** a composite action reaproveita **steps** dentro de um job seu. O reusable workflow reaproveita **jobs inteiros** (com o próprio runner, permissões e secrets).
