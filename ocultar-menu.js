// Tira páginas do menu de um pacote do site (cdn/<N>/config.json) sem apagá-las: continuam abrindo por link
// (?page=Nome) e por botões dentro do app. O Timesheet fora do menu também fica PAUSADO: só gestores usam (config.pausado). Uso: node ocultar-menu.js <pasta cdn/N> Timesheet [Outra...]
const fs = require('fs'); const path = require('path')
const [dir, ...nomes] = process.argv.slice(2)
const f = path.join(dir, 'config.json')
const c = JSON.parse(fs.readFileSync(f, 'utf8'))
const ids = Object.keys(c.pages).filter(id => nomes.includes(c.pages[id].label))
if (ids.length !== nomes.length) { console.error('página não encontrada: ' + nomes.join(', ')); process.exit(1) }
const antes = c.pageStructure.length
c.pageStructure = c.pageStructure.filter(p => !ids.includes(Object.keys(p)[0]))
if (nomes.includes('Timesheet')) Object.values(c.widgets).filter(w => /timesheet-pc403/.test(w.uri)).forEach(w => { w.config = { ...w.config, pausado: true } })
fs.writeFileSync(f, JSON.stringify(c, null, 2))
console.log(`menu sem: ${nomes.join(', ')} (${antes - c.pageStructure.length} removida(s) agora)`)
