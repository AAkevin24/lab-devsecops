#!/usr/bin/env bash
# Cria um repositório Git de treino em /tmp/git-lab com duas branches divergentes,
# para praticar merge, rebase, squash e resolução de conflito (Módulo 1).
set -euo pipefail

DIR=/tmp/git-lab
rm -rf "$DIR" && mkdir -p "$DIR" && cd "$DIR"
git init -q -b main
git config user.email "lab@exemplo.com"
git config user.name "Lab"

printf 'versao=1\ntimeout=30\n' > config.txt
git add . && git commit -qm "feat: config inicial"
echo "# App" > README.md && git add . && git commit -qm "docs: readme"

# Branch feature, criada a partir daqui
git checkout -qb feature/timeout
sed -i.bak 's/timeout=30/timeout=60/' config.txt && rm -f config.txt.bak
git commit -qam "feat: aumenta timeout para 60"
echo "retries=3" >> config.txt && git commit -qam "feat: adiciona retries"
echo "debug=true" >> config.txt && git commit -qam "wip: debug temporario"

# Enquanto isso, a main andou e mexeu na MESMA linha (vai gerar conflito)
git checkout -q main
sed -i.bak 's/timeout=30/timeout=45/' config.txt && rm -f config.txt.bak
git commit -qam "fix: timeout 45 em producao"
echo "Licença MIT" > LICENSE && git add . && git commit -qm "chore: licença"

echo "Repositório criado em $DIR"
echo
git log --oneline --graph --all
cat <<'MSG'

Exercícios (detalhes no README, Módulo 1):
  1. cd /tmp/git-lab && git checkout feature/timeout
  2. Faça REBASE da feature sobre a main e resolva o conflito.
  3. Rode este script de novo e, desta vez, faça MERGE. Compare os grafos.
  4. Use 'git rebase -i main' para remover o commit "wip: debug temporario".
MSG
