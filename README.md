# RUSH IT! 0.1.1 — Mobile Experience

Laboratório de parkour R6 com sete pistas. O mesmo controlador executa os movimentos no celular, no computador e com gamepad.

## Abrir no Studio

1. Baixe [RushIt_0.1.1.rbxl](RushIt_0.1.1.rbxl) usando o botão de download do arquivo no GitHub.
2. No Roblox Studio, use **File → Open from File**. No Linux Mint, abra o Studio pelo Vinegar e selecione o arquivo baixado.
3. Use **Play** para entrar com um avatar. O projeto já contém os scripts, o cenário e os eventos de rede. Não é necessário executar o instalador da 0.1.0.
4. Para conferir a interface no computador, use o emulador de dispositivos do Studio com um celular em paisagem e simulação de toque. Para jogar pelo aplicativo Roblox em Android ou iOS, publique uma experiência de teste com acesso para sua conta.

## No celular

- Mova o joystick esquerdo aos poucos para andar. Leve até a borda para correr. Arraste a metade direita livre para girar a câmera.
- **Seta verde** aciona salto, salto na parede, transposição ou subida de borda conforme a situação.
- **Setas amarelas** ativam o impulso de chão ou aéreo. O número indica o tempo de recarga. Um traço indica indisponibilidade.
- **Ícone azul** inicia um slide em velocidade ou uma cambalhota perto do impacto. Para saltar após deslizar, toque na seta verde.
- Abra **•••** na parte superior. Em **Toque**, ajuste tamanho, opacidade, zona morta, vibração e qualidade. Desative o sprint automático para exibir o botão **Correr**, que alterna o sprint manual.
- Em **Editar posições e tamanhos**, arraste um botão para selecioná-lo e use + ou −. **Restaurar layout** redefine as três posições e tamanhos. As posições são relativas à área segura. Se uma configuração não couber após uma mudança de tela, o jogo reposiciona os botões.
- Em **Câmera**, ajuste os dois eixos, a suavização, o impacto, a inclinação, o FOV e as linhas de velocidade. Em **Pistas**, escolha 1 a 7 ou retorne ao checkpoint.

A pista 6 combina corrida, slide no túnel, salto, impulso aéreo, corrida na parede esquerda, salto para fora e cambalhota. Continue apontando o joystick para a frente ao entrar na parede. Acione o azul pouco antes de tocar o chão.

## Teclado e controle

| Ação | Teclado | Gamepad |
| --- | --- | --- |
| Direção e câmera | WASD e mouse | Analógicos esquerdo e direito |
| Sprint | Shift | RT ou L3, além do sprint analógico configurável |
| Salto contextual | Espaço | A |
| Impulso | Q | X |
| Slide e rolamento | C ou Ctrl | B |
| Checkpoint | Backspace | Direcional para baixo |

No PC, 1–7 escolhem as pistas, F2 abre a câmera, F3 mostra informações de movimento e H alterna o painel. As teclas de treino dependem de Config.Test.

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

Antes de distribuir, teste três dedos simultâneos, chat e menu do Roblox, perda de foco, morte e respawn, mudanças entre toque e controle Bluetooth, túnel, Wall Slide e combo da pista 6. Verifique se outro jogador vê as animações, se as configurações voltam após reconectar e se o desempenho se mantém com vários jogadores.
