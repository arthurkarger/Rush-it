# Weapon Test 0.1.0

Estande individual com M4A4, carregadores de 30 e reserva ilimitada. A câmera e a movimentação são locais. O servidor admite só um jogador. Ajustar também Max Players para 1 no painel evita que o matchmaking encaminhe outra pessoa para uma sessão ocupada.

![Inspeção no Blender](art/inspect.jpg)

| Ação | PC | Celular |
|---|---|---|
| Movimento e mira | WASD e mouse | Analógico esquerdo e arrasto à direita |
| Tiro automático | Segure o botão esquerdo | Segure TIRO e arraste para mirar, ou use outro dedo |
| Recarga e inspeção | R e F | RECAR. e VER |
| Andar e agachar | Shift e Ctrl ou C | ANDAR e ABAIXAR |
| Pular | Espaço | PULAR |
| Sensibilidade da sessão | – e = ou colchetes | – e + |

## Calibração

Os centros do [spray publicado pela DMarket](https://dmarket.com/blog/csgo-spray-patterns/#m4a4) foram medidos quadro a quadro. Os pontos sobrepostos ou cortados são aproximados. Com 90 ms entre tiros, o carregador leva 2,61 s do primeiro ao último impacto. A projeção sem dispersão ocupa cerca de 71 × 104 px em 1600 × 900 com campo vertical de 73,74°. O grupo central [desta captura de CS:GO](https://www.instructables.com/Reaching-a-Higher-Rank-in-Counter-Strike-Global-Of/) ocupa aproximadamente 69 × 105 px. A comparação estima escala e forma. O campo de visão da captura e as condições do teste não foram confirmados.

A câmera acompanha 45% do recuo e acrescenta um impulso visual, conforme [Durst](https://davidbdurst.com/blog/csknow_recoil.html). A recuperação diferencia sequências curtas e longas conforme a [Valve](https://blog.counter-strike.net/second-shot/). Os [valores da M4A4](https://counterstrikego.com/guides/cs2-m4a4/) usados como aproximação incluem parâmetros de CS2. Movimento, retorno da câmera e recuperação entre rajadas são adaptações.

O Blender gera a geometria e materiais procedurais. O jogo usa as transformações exportadas, materiais nativos e animação local. As imagens são renders do Blender. O áudio combina amostras nativas e efeitos do Creator Store (55224766 e 9116669896) com envelopes, filtros e variação de tom. Não há arquivos de áudio da Valve.

## Build e testes

Na raiz do repositório, use Rojo 7.6.1, Luau e Lune 0.11.2.

```sh
rojo build fps/default.project.json -o FPS.rbxlx
luau fps/tests/spray.luau
lune run fps/tests/place
```

O teste de integração simula serviços e controles sobre o arquivo Rojo. O desempenho e a reprodução de áudio dependem do cliente Roblox. Para regenerar a geometria com o Blender 4.3, execute `blender -b -P fps/art/rifle.py`. A opção `-- preview` também grava a cena e os dois renders no diretório atual.
