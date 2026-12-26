# Histórico do RUSH IT!

## 0.1.1 — HUD e treino livre

- A praça ocupa 144 × 124 studs. O spawn e o retorno de treino usam o centro. Os atalhos numéricos para as sete pistas saíram junto com os percursos.
- O arquivo anterior completo está em [RushIt_0.1.1_Pistas.rbxl](backups/RushIt_0.1.1_Pistas.rbxl).
- A interface de treino fica oculta por padrão. H, F2 e F3 abrem os painéis redesenhados. O editor e os ajustes de toque mantêm as preferências da 0.1.1.
- Os três comandos de toque usam ícones próprios, inversão de cores e animações curtas. A recarga aparece dentro do botão de impulso.
- Os parâmetros e controladores de movimento, as animações R6, a câmera em jogo, o joystick e a replicação permanecem iguais. A vista inicial do editor enquadra a praça.
- O arquivo contém 212 objetos e 32 scripts. A leitura binária, a compilação Luau e as verificações de layout e transições em ambiente simulado foram feitas fora do Roblox Studio. Falta validar a renderização e a interação no Studio e em dispositivos reais.

## 0.1.1 — Mobile Experience

- Controle analógico relativo à câmera, sprint automático opcional e botão de sprint manual.
- Três botões contextuais, identificação independente dos dedos e resposta ao início do toque. Alternância entre tela, teclado, mouse e gamepad.
- Órbita mobile com sensibilidade por eixo e suavização ajustável. Proteção contra colisão da câmera e ajustes de conforto.
- HUD adaptado à área segura, editor com proteção contra sobreposição, restauração e acesso às sete pistas.
- Validação de preferências no servidor e gravação agrupada no DataStore, com uso local em caso de indisponibilidade.
- Perfis de efeitos Baixo, Médio e Alto. O limite de velocidade, as recargas e as verificações de movimento continuam compartilhados.
- Janela de salto ajustada de 150 para 120 ms, impulso de 92 para 100 ms e slide mantido em 115 ms. O tempo de tolerância após sair da plataforma continua em 120 ms.
- Lugar atualizado para 631 objetos e 32 scripts. O cenário, o R6, as poses e o validador de movimento da versão anterior foram mantidos.

A leitura binária e a compilação dos scripts foram verificadas fora do Studio. O emulador do Studio e aparelhos físicos ainda precisam validar a interação, a persistência, a replicação e a taxa de quadros.

## 0.1.0 — Momentum Foundation

Cópia original do projeto fornecido pelo autor. Contém 623 objetos e 25 scripts, incluindo os controladores de movimento, animação R6, efeitos, câmera, checkpoints e validação multiplayer.

SHA-256 do arquivo original `d3103f58519b3431000807eccaf9998f8f261e301a743378da8826ee038aa5d7`.
