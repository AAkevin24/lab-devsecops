# Pipeline padrão: <nome>

> Documentação para os times que vão USAR o pipeline. Objetivo: alguém de outro time
> consegue adotar em 10 minutos sem precisar te chamar.

## O que ele faz
Diagrama ou lista das etapas, na ordem, e o que quebra o build em cada uma.

## Como usar (quick start)
```yaml
# cole no .github/workflows/ci.yml do seu repositório
jobs:
  ci:
    uses: minha-org/pipelines/.github/workflows/reusable-python-ci.yml@v1
    with:
      python-version: "3.12"
```

## Parâmetros (inputs)
| Input | Obrigatório | Padrão | Descrição |
|---|---|---|---|
| | | | |

## Pré-requisitos
Secrets, permissões, roles IAM, estrutura de pastas esperada.

## Gates de segurança
O que bloqueia o merge (ex.: CRITICAL/HIGH com correção disponível) e o que só alerta.

## Como tratar um falso positivo / exceção
Passo a passo + quem aprova + prazo de validade da exceção.

## Troubleshooting
| Erro | Causa provável | Como resolver |
|---|---|---|
| | | |

## Versionamento e changelog
Como as versões são publicadas (tags v1, v1.2.0) e onde ver o que mudou.

## Contato
Canal/time responsável.
