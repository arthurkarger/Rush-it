# Musical Chairs! · 0.1.0

[Roblox](https://www.roblox.com/games/77891325947092) · [Interface no Figma](https://www.figma.com/design/5At9cOw46UHDvFH5Nr265p) · [Cadeiras](art/Cadeiras.jpg)

![Disco Dome renderizada no Blender](art/DiscoDome.jpg)

## Jogar

Com duas pessoas na fila, a partida começa após 15 segundos. Aguarde a parada de verdade. A pausa falsa não libera os assentos. Ao ver **SIT DOWN!**, use o analógico, WASD ou toque em uma cadeira. Chegar perto basta para sentar. Círculos verdes identificam lugares livres. O servidor aceita apenas a direção do movimento e decide quem chegou primeiro. Em empates no mesmo passo da simulação, vence a menor distância. A ordem de sorteio da rodada desempata distâncias iguais.

Até 20 participantes por partida. A lotação real do servidor também depende da configuração da Place no Creator Hub. Quem entra depois pode assistir. AFK tira você da fila. O botão de qualidade ajusta os efeitos locais e a frequência de atualização visual sem mudar a simulação.

**Treino** coloca um jogador contra cinco bots. Para Hindraa3, **DEV → 20 • Bots** começa com 19 bots. Durante esse treino, o botão de evento aplica o nome exibido e avança a seleção. **Pular** encerra a fase atual. **Final** leva ao duelo. A fila pública tem prioridade. O treino não gera vitórias, XP ou prêmios da partida.

## Apresentação e áudio

- As imagens são renders de produção do Blender. O motor monta o palco ao entrar em Play. O Studio em modo de edição mostra o projeto de scripts. As superfícies, a iluminação e as bordas podem diferir no Roblox.
- `art/stage.py` modela os objetos, renderiza o catálogo e o cenário e gera os dados em `src/shared/Models.luau`. Execute `blender -b -P art/stage.py` na raiz. Requer a fonte DejaVu Sans Bold no caminho indicado pelo script.
- `art/audio` contém cinco gravações originais de 16 segundos. O jogo toca arranjos simplificados derivados dessas gravações com amostras nativas. Não há IDs de áudio enviados ao Roblox. Para recalcular a partitura, execute `python art/score.py` com FFmpeg, NumPy e SciPy.
- As oito danças, poses de preparação, corrida, assento, queda e vitória usam os motores do R6. A eliminação usa impulso físico com pose animada.
- O ranking é do servidor atual. A loja é cosmética. O perfil usa o DataStore MusicalChairs_01, com bloqueio de sessão e salvamento periódico. A interface avisa se a leitura inicial falhar e a sessão ficar temporária.

## Validação

```sh
rojo build -o MusicalChairs.rbxlx
find src -name '*.luau' -print0 | xargs -0 luau-compile --null
luau tests/cycle.luau tests/session.luau
lune run tests/model MusicalChairs.rbxlx
```

Os testes usam 30 partidas de 20 participantes simulados, desconexões, empates, modificadores, inatividade e transações. A integração abre o RBXLX e executa scripts com serviços simulados. Controles físicos, renderização, latência de rede, persistência no serviço real e desempenho em aparelho ainda precisam de teste no Roblox.

A publicação em main valida os IDs e só envia a Place 77891325947092 do universo 10795145990. O artefato MusicalChairs-Place fica no GitHub Actions.
