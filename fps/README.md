# Weapon Test 0.3.0

Estande individual com braços R6 em primeira pessoa. As quatro armas de fogo têm carregadores independentes e reserva ilimitada. Trocar de arma interrompe a recarga. O servidor admite uma pessoa por vez.

| M4A4 | USP-S | Faca |
|---|---|---|
| ![M4A4](art/ready.jpg) | ![USP-S](art/USPready.jpg) | ![Faca](art/Knifeready.jpg) |
| ![Modelo M4A4](art/inspect.jpg) | ![Modelo USP-S](art/USPinspect.jpg) | ![Modelo Faca](art/Knifeinspect.jpg) |

| 4 · AK-47 | 5 · AWP | 6 · Karambit |
|---|---|---|
| ![AK-47](art/AK47ready.jpg) | ![AWP](art/AWPready.jpg) | ![Karambit](art/Karambitready.jpg) |
| ![Modelo AK-47](art/AK47inspect.jpg) | ![Modelo AWP](art/AWPinspect.jpg) | ![Modelo Karambit](art/Karambitinspect.jpg) |

Prévia dos modelos no Blender. A cor dos braços em jogo acompanha o avatar quando disponível.

| Ação | PC | Celular |
|---|---|---|
| Movimento e mira | WASD e mouse | Analógico esquerdo e arrasto à direita |
| Selecionar | B para o menu, 1 a 6, roda ou Q para voltar | ARMAS abre o menu e TROCA volta à anterior |
| M4A4 e AK-47 | Segure o botão esquerdo | Segure TIRO e arraste para mirar, ou use outro dedo |
| USP-S | Clique esquerdo para disparar, direito para trocar o silenciador | TIRO, TIRAR ou ABAFAR |
| AWP | Clique para atirar, botão direito para os dois níveis de zoom | TIRO e ZOOM |
| Faca e karambit | Esquerdo para corte, direito para estocada | CORTE e ESTOC. |
| Recarga e inspeção | R e F | RECAR. e VER |
| Andar e agachar | Shift e Ctrl ou C | ANDAR e ABAIXAR |
| Pular | Espaço | PULAR |
| Sensibilidade da sessão | – e = ou colchetes | – e + |

A karambit gira ao equipar. Pressione F ou VER para executar dois giros, examinar a lâmina e girar no sentido oposto. Atacar interrompe a inspeção.

## Calibração

A [AK-47](https://www.cs2weaponcompare.com/weapons/ak-47) usa 30 disparos com intervalo de 100 ms. Os pontos foram estimados a partir da [sequência da DMarket](https://dmarket.com/blog/csgo-spray-patterns/#ak-47). A [AWP](https://cs2.gs/weapons/awp/) tem cinco disparos, ciclo de 1,455 s, dois níveis de zoom e retorno automático à mira depois de acionar o ferrolho. A dispersão varia com velocidade, postura e tempo de estabilização da mira.


Os centros do [spray publicado pela DMarket](https://dmarket.com/blog/csgo-spray-patterns/#m4a4) foram medidos quadro a quadro. Os pontos sobrepostos ou cortados são aproximados. Com 90 ms entre tiros, o carregador leva 2,61 s do primeiro ao último impacto. A projeção sem dispersão ocupa cerca de 71 × 104 px em 1600 × 900 com campo vertical de 73,74°. O grupo central [desta captura de CS:GO](https://www.instructables.com/Reaching-a-Higher-Rank-in-Counter-Strike-Global-Of/) ocupa aproximadamente 69 × 105 px. A comparação estima escala e forma. O campo de visão da captura e as condições do teste não foram confirmados.

A câmera acompanha 45% do recuo e acrescenta um impulso visual, conforme [Durst](https://davidbdurst.com/blog/csknow_recoil.html). A recuperação diferencia sequências curtas e longas conforme a [Valve](https://blog.counter-strike.net/second-shot/). Os [valores da M4A4](https://counterstrikego.com/guides/cs2-m4a4/) usados como aproximação incluem parâmetros de CS2. Movimento, retorno da câmera e recuperação entre rajadas são adaptações.

O Blender gera a geometria e materiais procedurais. O jogo usa as transformações exportadas, materiais nativos e animação local. As imagens são renders do Blender. O disparo da M4A4 mantém o áudio 128377509563291 fornecido pelo criador. Os demais efeitos e a alternativa para áudio indisponível usam amostras nativas e efeitos do Creator Store.

A [USP-S](https://www.cs2weaponcompare.com/weapons/usp-s) usa 12 tiros, ciclo mínimo de 170 ms e recarga de 2,17 s. O perfil vertical e a transição do silenciador são aproximações. A faca aplica marcas curtas por contato na parede ou no piso, com alcance limitado e animações próprias.

## Build e testes

Na raiz do repositório, use Rojo 7.6.1, Luau e Lune 0.11.2.

```sh
rojo build fps/default.project.json -o FPS.rbxlx
luau fps/tests/spray.luau
lune run fps/tests/place
```

O teste de integração simula serviços e controles sobre o arquivo Rojo. O desempenho e a reprodução de áudio dependem do cliente Roblox. Para regenerar a geometria com o Blender 4.3, execute `blender -b -P fps/art/rifle.py`. Use `-- USP`, `-- Knife`, `-- AK47`, `-- AWP` ou `-- Karambit` para os outros modelos. Acrescente `preview` após o separador para salvar a cena em fps/art e renders da arma no diretório atual. Os braços são criados pelo script Viewmodel durante o jogo.
