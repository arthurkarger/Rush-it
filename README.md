# RUSH IT! 0.1.1 — HUD e treino livre

Uma praça de treino livre para praticar parkour R6 no celular, no computador e com gamepad. A versão continua em **0.1.1**. A cópia anterior está em [RushIt_0.1.1_Pistas.rbxl](backups/RushIt_0.1.1_Pistas.rbxl).

## Abrir no Studio

1. Baixe [RushIt_0.1.1.rbxl](RushIt_0.1.1.rbxl) usando o botão de download do arquivo no GitHub.
2. No Roblox Studio, use **File → Open from File**. No Linux Mint, abra o Studio pelo Vinegar e selecione o arquivo baixado.
3. Use **Play** para entrar com um avatar. O projeto já contém os scripts, o cenário e os eventos de rede. Não é necessário executar o instalador da 0.1.0.
4. Para conferir a interface no computador, use o emulador de dispositivos do Studio com um celular em paisagem e simulação de toque. Para jogar pelo aplicativo Roblox em Android ou iOS, publique uma experiência de teste com acesso para sua conta.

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
| Voltar ao centro | Backspace | Direcional para baixo |

No PC, a HUD começa oculta. **H** alterna o painel de movimento e controles. **F2** abre as opções de câmera e **F3** alterna o diagnóstico. Pressione a mesma tecla para fechar o painel. O retorno ao centro depende de Config.Test.

## Preferências e desempenho

O servidor valida as preferências e usa o DataStore RushIt_Input_v1. As alterações são agrupadas antes de gravar. Um erro de leitura impede a substituição dos dados existentes por valores padrão. Se aparecer **Ajustes nesta sessão**, os controles continuam utilizáveis sem persistência. No Studio, use uma experiência de teste publicada e habilite o acesso do Studio aos serviços de API apenas se precisar verificar a persistência.

Os perfis Baixo, Médio e Alto alteram as partículas, trilhas, linhas e a distância de reprodução dos efeitos remotos. Comece pelo Médio. 60 FPS no Galaxy S24 Ultra é uma meta que depende de medição física.

## Organização

- [original](original/) guarda o RBXL 0.1.0 intacto e os 25 fontes extraídos.
- [src](src/) espelha os serviços do RBXL atualizado. Arquivos .client.luau e .server.luau são os pontos de entrada. Os demais são ModuleScripts.
- InputController unifica os comandos. MobileController gerencia os toques. TouchLayout, TouchWidgets e TouchMenu cuidam da interface. TouchCamera trata a órbita. MobileSettings define faixas válidas e PreferenceService grava os ajustes.
- O projeto contém o RemoteEvent Preferences em ReplicatedStorage/RushIt/Remotes e o manifesto em ServerStorage/RushItVersionManager.
- Alterações no GitHub não se sincronizam automaticamente com o Studio. Mantenha o lugar binário e os fontes correspondentes na mesma revisão.

## Verificação em dispositivo

Antes de distribuir, teste três dedos simultâneos, chat e menu do Roblox, perda de foco, morte e respawn, mudanças entre toque e controle Bluetooth, túnel, Wall Slide e queda do mirante. Verifique se outro jogador vê as animações, se as configurações voltam após reconectar e se o desempenho se mantém com vários jogadores.
