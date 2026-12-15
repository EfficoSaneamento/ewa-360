# EWA 360 · PC 403

Site do EWA 360 (Experience Builder), publicado pelo GitHub Pages em
https://efficosaneamento.github.io/ewa-360/

| Pasta | App | Páginas |
|---|---|---|
| `sabesp/` | PC 403 - MODELAGEM SABESP 1 (app 1) · **em standby desde 12/11/2026** (não é regerado) | Visão geral · Database · Concepções · Indicadores |
| `interno/` | PC 403 - MODELAGEM SABESP (app 0) | as anteriores + Produtividade · Timesheet · Editar |
| `homolog/` | cópia de teste do interno, com os dados reais e **sem gravar nada** | as mesmas do interno |

## Segurança
- **Este repositório não contém dados.** Tem só o código do site (HTML/JS gerados pelo Experience Builder).
- Todos os dados ficam em itens **privados** do ArcGIS Online (efficoutilities), compartilhados com a
  organização e com o grupo SABESP Consult. Sem login, as páginas abrem vazias.
- O login usa o aplicativo OAuth **"EWA 360 (GitHub Pages)"** (clientId público por natureza, só aceita
  redirecionamento para `efficosaneamento.github.io`).
- Não coloque aqui planilhas, exportações, tokens ou senhas.

## Como atualizar
1. No Experience Builder local (`C:\exb`), ajuste o app e clique em **Publicar**.
2. Gere o build de produção: `npm run build:for-download` em `C:\exb\client`.
3. Gere o pacote e substitua a pasta `interno/` (script `atualizar-site.ps1`; `-ComSabesp` regera também `sabesp/`).
4. `git add -A && git commit -m "Atualização" && git push`.

## Homologação
1. `atualizar-site.ps1 -Homolog`, commit e push: a novidade aparece só em `/ewa-360/homolog/`.
2. Aprovou? `atualizar-site.ps1 -Promover`, commit e push: o interno recebe exatamente a versão testada.

**Fora do menu do oficial (desde 15/12/2026):** Timesheet, enquanto é ajustado na homologação. A página continua abrindo pelo link `/ewa-360/interno/?page=Timesheet` (gestores: Demandas, Produtividade e BM). Para voltar ao menu, esvazie `$ForaDoMenuOficial` no `atualizar-site.ps1` e gere de novo.

O bloqueio de gravação fica em `homolog-aviso.html`. A página Indicadores vem de uma tabela do ArcGIS, então mudanças nela não passam por aqui.

Código-fonte dos widgets: `C:\exb\client\your-extensions\widgets` (effico-executive, timesheet-pc403,
previsto-realizado-pc403, produtividade-pc403, shared-code/pc403.ts).
