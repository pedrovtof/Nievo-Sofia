
# Template

YYYY-MM-DD - [TYPE] - [GENERAL-DESCRIPTION]

## Details

- [DETAILS] - [IMPACT] - [AUTHOR] - [DATE (YYYY-MM-DD)] - [BOARD-CARD] - [COMMIT-HASH]

## Types

- [NEW] - New feature
- [FIX] - Bug fix
- [CHG] - Change
- [DOC] - Documentation
- [TEST] - Test
- [REFACTOR] - Refactor
- [PERF] - Performance
- [SEC] - Security
- [BREAK] - Breaking change
- [ROLL] - Rollback
- [BUILD] - Build/CI/CD
- [OTHER] - Other

### Changelog

2026-12-01 - [BUILD] - Atualização do submódulo Nievo-AI e sincronização de skills, agentes customizados e configuração MCP

Detalhes:

- Atualização do submódulo Nievo-AI (branch develop) para o commit 8883d83 - Pedro Victor - 2026-12-01 - Card #14 - PENDING
- Criação de links simbólicos relativos em .agents/skills/ para as 13 novas skills (github-card, postman, setup, python-alembic-gen-index, python-alembic-gen-insert, python-alembic-gen-keys e 7 skills javascript-gen-next-mui-material-*) - Pedro Victor - 2026-12-01 - Card #14 - PENDING
- Criação do diretório .agents/agents/ e links simbólicos relativos para os 5 agentes customizados (documentation-admin, dotnet-admin, git-admin, javascript-front-admin e nievo-orchestrator) - Pedro Victor - 2026-12-01 - Card #14 - PENDING
- Configuração do plugin MCP em escopo de projeto (.agents/plugins/nievo/plugin.json, mcp_config.example.json, mcp_config.json local, mcp_secrets_example.txt e mcp_secrets.env local) com proteção no .gitignore - Pedro Victor - 2026-12-01 - Card #14 - PENDING

---

2026-10-31 - [BUILD] - Migração das regras de IA e skills para o submódulo Nievo-AI

Detalhes:

- Adição do submódulo Nievo-AI (Nievo-Skills) e criação de links simbólicos para AI e .agents/skills - Pedro Victor - 2026-10-31 - Card #11 - pendente
- Atualização do GEMINI.md para apontar para as diretrizes no submódulo Nievo-AI - Pedro Victor - 2026-10-31 - Card #11 - pendente

---


2026-10-14 - [BUILD] - Alteração do gatilho do workflow do Gemini para execução manual

Detalhes:

- Mudança do evento de disparo de pull_request para workflow_dispatch no workflow gemini-pr-review.yml para execução manual sob demanda - Pedro Victor - 2026-10-14 - Sem card - pendente

---

2026-10-14 - [CHG] - Atualização do design system e paleta de cores para o estilo Cyber-Glassmorphic

Detalhes:

- Definição da estética Cyber-Glassmorphic, paleta de cores cósmica/neon e tokens visuais em DESIGN.md - Pedro Victor - 2026-10-14 - Sem card - f0ab69e
- Inclusão dos protótipos de tela mobile (login) e novos assets de logotipo - Pedro Victor - 2026-10-14 - Sem card - f0ab69e
- Remoção de protótipos legados e brief desatualizado em AI/Desing - Pedro Victor - 2026-10-14 - Sem card - f0ab69e

---

2026-10-14 - [DOC] - Proibição explícita de git pull e git push no fluxo da skill git-commit

Detalhes:

- Adição de diretrizes e checklist proibindo explicitamente operações remotas (git pull e git push) durante o ciclo de commit na skill git-commit - Pedro Victor - 2026-10-14 - Sem card - 862e310

---

2026-10-14 - [BUILD] - Ajuste nas instruções do workflow de code review do Gemini

Detalhes:

- Inclusão de diretriz de concisão e objetividade nas revisões automáticas de PR - Pedro Victor - 2026-10-14 - Sem card - a4af0e9

---

2026-10-14 - [BUILD] - Configuração de normalização de quebras de linha e espaços em branco (.gitattributes e .editorconfig)

Detalhes:

- Criação do .gitattributes para normalização automática de LF e prevenção de conflitos de CRLF entre Windows, Mac e Linux - Pedro Victor - 2026-10-14 - Sem card - 52dd97f
- Criação do .editorconfig para padronização de quebra de linha (LF), encoding (UTF-8) e remoção de espaços em branco nos editores - Pedro Victor - 2026-10-14 - Sem card - 52dd97f
- Atualização do README.md com referências às boas práticas de normalização e editorconfig - Pedro Victor - 2026-10-14 - Sem card - 52dd97f

---

2026-10-14 - [DOC] - Resolução de sugestões do code review (SOLID, DI, logging, performance e formato de data ISO 8601)

Detalhes:

- Inclusão de diretrizes de SOLID (SRP/DIP) nos diagramas de classe - Pedro Victor - 2026-10-14 - Sem card - 6142b48
- Inclusão de diretrizes de DI, logging e monitoramento nos diagramas de sequência - Pedro Victor - 2026-10-14 - Sem card - 6142b48
- Inclusão de diretrizes de performance de queries no DBML - Pedro Victor - 2026-10-14 - Sem card - 6142b48
- Padronização do formato de data para YYYY-MM-DD (ISO 8601) no changelog e skill de commit - Pedro Victor - 2026-10-14 - Sem card - 6142b48

---

2026-10-14 - [DOC] - Atualização de links absolutos para caminhos relativos nas skills de documentação e git

Detalhes:

- Substituição de referências file:// por caminhos relativos nos arquivos de skills para portabilidade do repositório - Pedro Victor - 2026-10-14 - Sem card - ef0247c

---

2026-10-14 - [BUILD] - Configuração de diretrizes de IA, skills de agentes e padronização de documentação

Detalhes:

- Criação e padronização das skills de git, mermaid, dbdiagram e orquestrador de documentação - Pedro Victor - 2026-10-14 - Sem card - 8f12ea7
- Configuração de regras globais em GEMINI.md, AI/Rules.md e AI/Default.md - Pedro Victor - 2026-10-14 - Sem card - 8f12ea7
- Atualização do mkdocs.yml e inclusão da seção de regras de negócio - Pedro Victor - 2026-10-14 - Sem card - 8f12ea7
- Adição do arquivo .gitignore para o repositório - Pedro Victor - 2026-10-14 - Sem card - 8f12ea7

---

2026-07-10 - [BUILD] - Criação dos arquivos base de AI e makefile

Detalhes: 

---

2026-03-22 - [DOC] - Criação do arquivos principais de logs

Detalhes:

- Criação do arquivo de changelog - Pedro Victor - 2026-03-22 - Sem carde - [N/A]
- Criação do serviço de documentação - Pedro Victor - 2026-03-22 - Sem carde - [N/A]
- Atualização do arquivo de readme - Pedro Victor - 2026-03-22 - Sem carde - [N/A]
