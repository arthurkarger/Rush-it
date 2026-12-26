# Histórico do RUSH IT!

## 0.1.2 — Flow & Momentum

- Aceleração, frenagem e curvas revistas. Fim do dash, slide, Roll e transposição agora pode levar direto à corrida. A matriz de estados diferencia cancelamento e término.
- O slide usa a inclinação e o salto transfere parte da velocidade horizontal para a subida. O dash responde ao direcional ou à câmera e perde força gradualmente.
- A corrida na parede verifica altura, continuidade, normal, distância e espaço à frente. O salto aproveita a velocidade tangencial e pode levar à parede oposta.
- Vault e Mantle seguem a altura e a profundidade do obstáculo, com conferência de espaço livre e destino. A aterrissagem usa três intensidades e uma janela de 210 ms para Roll.
- Animações procedurais dos seis motores R6 com balanço em curvas, impulsos assimétricos e recuperação. A câmera recua gradualmente e usa FOV de 70 a 87 graus.
- Trilhas de até 4,1 studs durante impulsos, dissipação em até 100 ms e limpeza após retorno ao checkpoint. Partículas de contato e anéis menores.
- AudioController reproduz efeitos espaciais com sons do cliente Roblox e limites por personagem. A vibração opcional acompanha ações aceitas localmente.
- Validação de recargas, contatos e tempo acumulado em alta velocidade. Diagnóstico ampliado no PC e no celular. Preservados os controles, o editor do HUD, as preferências e as sete pistas.
- Projeto com 632 objetos e 33 scripts. A cópia 0.1.1 permanece no repositório.

Verificações locais de estrutura, compilação, simulação simplificada e layout concluídas. A avaliação de animações, áudio, câmera, colisões reais, rede, respawn, vibração e desempenho depende do Studio e de dispositivos físicos.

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
