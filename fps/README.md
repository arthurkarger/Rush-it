# Tactical FPS — configuração inicial

Novo projeto independente de DON’T SINK!. Não reutiliza os scripts de parkour do Rush It!

- Universe ID: 10795145990
- Place ID: 77891325947092
- Versão antiga preservada em `backup/rush-it-0.2.1` e nos arquivos históricos.
- Fonte do FPS: `fps/`. Rojo 7.6.1.

## Build

`rojo build fps/default.project.json -o FPS.rbxlx`

O workflow FPS verifica a montagem e disponibiliza o mapa como artefato. O secret do repositório é `ROBLOX_API_KEY`, com acesso somente à experiência de FPS. Nunca exponha seu valor. Não copie IDs ou secrets de DON’T SINK!.

A publicação ainda está bloqueada por `publishEnabled: false` em `fps/release.json`, para não substituir o mapa atual por um scaffold vazio. Quando o primeiro protótipo estiver pronto e autorizado para publicação, ajuste para `true`; o workflow publica mudanças em main somente na Place 77891325947092. Mantenha os IDs fixos e não publique o parkour.

Ainda não há gameplay: este diretório é apenas o ponto de partida para o protótipo.
