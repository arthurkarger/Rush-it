# RUSH IT! 0.2.1 — Islands Overhaul

Abra [RushIt_0.2.1.rbxl](RushIt_0.2.1.rbxl) pelo menu **File → Open from File** do Roblox Studio. No Linux Mint, abra o Studio pelo Vinegar. Clique em **Play** para começar. As ilhas, os scripts e os eventos já estão dentro do arquivo.

## Escolher o cenário

Com o Play parado, abra **Explorer → ServerStorage → Mapa** e edite a propriedade **Value**. A troca acontece ao iniciar a sessão. No modo de edição, a vista inicial sempre mostra Wildwood.

| Value | O que explorar |
| --- | --- |
| Wildwood Island | Ilha padrão. Saia da vila pelo bosque para chegar à nascente. Atravesse as pontes ou os troncos para alcançar a abadia. A galeria sob a cachoeira liga as duas encostas. |
| Frostpeak Island | Siga pelo lago até a encosta leste para a subida mais suave. Tente os saltos do flanco oeste ou a fenda da face sul. A galeria de gelo liga a base, o fiorde e o pinheiral. |
| Treino | Praça de treino livre da 0.1.1, sem contagem. |

Cada vila tem 12 pontos de entrada. Após cair no oceano, o jogador volta ao último abrigo que visitou em terra firme ou à vila se ainda não tiver visitado nenhum. O comando de retorno manual limpa o abrigo e volta à vila. Os pontos não têm ordem obrigatória.

## Relógio das ilhas

O servidor registra o horário de início quando o primeiro controlador R6 sinaliza que está pronto. Todos os clientes calculam a contagem a partir desse horário, inclusive quem entrar depois. A cada ciclo são 60 segundos de movimento livre e três segundos de **TIME'S UP!**. O zero não teleporta ninguém. Os painéis e o editor de toque ocultam o relógio enquanto estiverem abertos. A contagem continua em segundo plano.

## Praça de treino

O jogador nasce no quadrado verde. Olhando na direção inicial, as passagens de Slide ficam à esquerda. À direita estão duas paredes paralelas separadas por 10 studs e a rampa. Atrás ficam as barreiras laranja de Vault, os blocos de salto e o mirante de 17 studs para praticar a cambalhota. Para voltar ao centro, use **Backspace**, o direcional para baixo ou **Voltar ao centro** nos ajustes de toque.

## No celular

- Mova o joystick esquerdo aos poucos para andar. Leve até a borda para correr. Arraste a metade direita livre para girar a câmera.
- **Seta para cima no fundo vermelho** aciona o salto, o salto na parede, o Vault ou o Mantle.
- **Seta dupla** ativa o Dash terrestre ou aéreo. Durante a recarga, o botão perde contraste e a faixa vermelha se preenche. No ar, o ícone mostra se há um impulso disponível.
- **Figura deslizando** inicia um Slide em velocidade ou um Roll pouco antes do impacto. Para um Slide Jump, toque na seta para cima durante o Slide.
- Abra **•••** na parte superior. Em **Toque**, ajuste tamanho, opacidade, zona morta, vibração e qualidade. Desative o sprint automático para exibir o botão **Correr**, que alterna o sprint manual.
- Em **Editar posições e tamanhos**, arraste um botão para selecioná-lo e use + ou −. **Restaurar layout** redefine as três posições e tamanhos. As posições são relativas à área segura. Se uma configuração não couber após uma mudança de tela, o jogo reposiciona os botões.
- Em **Câmera**, ajuste os dois eixos, a suavização, o impacto, a inclinação, o FOV e as linhas de velocidade.

## Teclado e controle

| Ação | Teclado | Gamepad |
| --- | --- | --- |
| Direção e câmera | WASD e mouse | Analógicos esquerdo e direito |
| Sprint | Shift | RT ou L3, além do sprint analógico configurável |
| Salto contextual | Espaço | A |
| Impulso | Q | X |
| Slide e rolamento | C ou Ctrl | B |
| Voltar à vila ou ao centro do treino | Backspace | Direcional para baixo |

No PC, os painéis auxiliares começam ocultos. **H** alterna o painel de movimento e controles. **F2** abre as opções de câmera e **F3** alterna o diagnóstico. Pressione a mesma tecla para fechar o painel. O retorno ao centro depende de Config.Test.

## Preferências e desempenho

O servidor valida as preferências e usa o DataStore RushIt_Input_v1. As alterações são agrupadas antes de gravar. Um erro de leitura impede a substituição dos dados existentes por valores padrão. Se aparecer **Ajustes nesta sessão**, os controles continuam utilizáveis sem persistência. No Studio, use uma experiência de teste publicada e habilite o acesso do Studio aos serviços de API apenas se precisar verificar a persistência.

Os perfis Baixo, Médio e Alto alteram as partículas, trilhas, linhas e a distância de reprodução dos efeitos remotos. Comece pelo Médio. 60 FPS no Galaxy S24 Ultra é uma meta que depende de medição física.

## Organização

- [original](original/) guarda o RBXL 0.1.0 intacto e os 25 fontes extraídos.
- [src](src/) espelha os serviços do RBXL atualizado. Arquivos .client.luau e .server.luau são os pontos de entrada. Os demais são ModuleScripts.
- InputController unifica os comandos. MobileController gerencia os toques. TouchLayout, TouchWidgets e TouchMenu cuidam da interface. TouchCamera trata a órbita. MobileSettings define faixas válidas e PreferenceService grava os ajustes.
- O projeto contém o RemoteEvent Preferences em ReplicatedStorage/RushIt/Remotes e o manifesto em ServerStorage/RushItVersionManager.
- Alterações no GitHub não se sincronizam automaticamente com o Studio. Mantenha o lugar binário e os fontes correspondentes na mesma revisão.

## Construção e dimensões

Para gerar o arquivo a partir dos fontes, use Python 3.10 ou superior com o pacote zstandard e a biblioteca liblz4. Na raiz do repositório, execute `python -m tools.build`. A base [RushIt_0.1.1.rbxl](RushIt_0.1.1.rbxl) fornece o avatar, os serviços, o treino e a interface. O gerador incorpora os fontes de [src](src/) e constrói as ilhas de [tools/islands](tools/islands/). O jogador só precisa do arquivo 0.2.1.

Os dois terrenos têm aproximadamente 500 studs de largura. Wildwood chega a 91 studs sobre o mar no mirante e Frostpeak a 128 no cume, antes das agulhas de gelo. As superfícies de gelo usam material comum, sem configuração especial de atrito. O oceano fica em Y = 0 e a recuperação é acionada quando o centro do avatar desce abaixo de Y = 1. O modo de treino mantém sua cota própria.

O dimensionamento usa velocidade de sprint de 36 studs/s, salto vertical inicial de 52 studs/s e gravidade de 196,2 studs/s². Em terreno nivelado, a estimativa balística em sprint é de 19,1 studs de alcance e 6,9 de altura. O deslocamento nominal durante o Dash é de 10,44 studs e durante o Air Dash, 13,2. O Wall Run requer pelo menos 22 studs/s e dura até 1,4 s. Esses cálculos são aproximações para desenho dos vãos.

## Referências de projeto

- As casas junto ao cais e as copas em volumes vêm do estudo visual de Moosewood. O relevo costeiro toma [Terrapin](https://fischepedia.com/wiki/terrapin-island/) como referência. [Snowcap](https://fisch.wiki/wiki/snowcap-island/) e [Northern Expedition](https://fisch.wiki/wiki/northern-expedition/) orientaram os contrastes entre chalés, gelo e rocha.
- [Mirror’s Edge](https://www.videogamer.com/previews/20080714093905-mirrors-edge-interview/) orientou a escolha de trajetórias pelo cenário e [Titanfall 2](https://www.digipen.edu/showcase/news/digipen-grads-get-future-first-person-shooters-respawn) o encadeamento das manobras.
- A composição do relógio usa os recortes, o contraste e o movimento gráfico estudados na [interface de Persona 5](https://personacentral.com/persona-5-panel-concept-development-ui/) e em Persona 5 Royal. O desenho é produzido pelos componentes nativos da HUD.
