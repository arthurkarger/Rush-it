# The Forgotten Lake · 0.1.0

Pescaria em terceira pessoa na antiga enseada de Elias. O ponto inicial fica na trilha ao sul, próximo ao píer. A cabana fica à esquerda de quem olha para o lago. No extremo norte, a Carpa Lunar surge em noites de aurora ou entre 22h30 e 1h45.

## Como jogar

Equipe a vara, oriente a câmera e segure o comando de pesca. Solte para lançar. Aguarde a boia afundar antes de fisgar. Recolha durante as pausas e solte nas arrancadas. A barra dourada acompanha a tensão e a verde acompanha a captura. A linha rompe após 0,55 s acima do limite. Caminhar mais de nove studs cancela o lance. Aproxime-se do balcão de Elias para vender.

| Ação | PC | Celular |
| --- | --- | --- |
| Equipar e guardar | 1 ou F | Vara |
| Mirar e ajustar distância | Mouse e roda | Arrastar e pinça |
| Arremessar, fisgar e recolher | Botão esquerdo | Botão de pesca |
| Cancelar | Q | Cancelar ou Guardar |
| Cesto e iscas | B | Cesto |
| Diário | J | Diário |
| Correr | Shift | Correr |

As três iscas são reutilizáveis. O cesto leva 80 peixes. A moeda fica guardada após a venda. Esta versão ainda não inclui compras ou melhoria de equipamento.

## Projeto

- Rojo 7.8.1. Execute `rojo build -o ForgottenLake.rbxlx` e abra a Place em modo Jogar. O servidor cria o terreno e os clientes montam o cenário em execução.
- A única configuração de publicação é o universo 10795145990 e a Place 77891325947092. O fluxo passa por compilação, integridade das malhas e testes antes do envio. O ensaio em uma versão salva requer o escopo adicional de execução Luau. Com o escopo habilitado, defina a variável de repositório ROBLOX_LUAU_EXECUTION como true para testar em uma versão salva antes da publicação. O prefixo [verify-place] no commit executa os testes na versão atual sem publicar novamente.
- A versão anterior está em `backup/fps-0.3.0-20d1b8f`. O repositório não armazena chaves de publicação.
- O servidor valida distância, arremesso sobre água, posição do jogador, sessão, peixes, peso, valor e proximidade do comerciante. O diário usa UpdateAsync, trava de sessão com validade e gravação periódica. Sem acesso a DataStores, o Studio permite teste temporário. Em produção a abertura falha de forma segura.
- [Direção da interface no Figma](https://www.figma.com/design/ch6sk1CSGIZHA6Akse9KOu). A página do diário usa ViewportFrame. Os perfis Baixo, Médio, Alto e Ultra alteram a densidade, distâncias, partículas e frequência das animações locais. Não alteram o limite de quadros do dispositivo.

## Arte e materiais

O gerador do Blender usa uma unidade por stud, Z vertical e Y norte. O empacotador converte (x,y,z) para (x,z,-y), quantiza posições, cores de vértice e índices, comprime com Zstandard e cria módulos para Rojo. Cada modelo em art/stats.json informa vértices, triângulos e primitivas de substituição exportadas. Os modelos GLB retêm UVs, textura de madeira e materiais. A versão de execução usa cores por vértice e materiais nativos. As colisões são volumes simplificados independentes da malha.

Com Blender 4.3 e zstd no PATH, rode os comandos a partir da raiz. A variável OUT escolhe a pasta de saída.

```sh
blender -b -P art/lake.py -- pack
blender -b -P art/lake.py -- rig
blender -b -P art/lake.py -- scene full
blender -b -P art/lake.py -- inspect
blender -b -P art/lake.py -- tackle
blender -b -P art/lake.py -- school
blender -b -P art/lake.py -- revise
```

O cliente usa EditableMesh quando disponível. A experiência publicada requer a opção **Enable Mesh / Image APIs** nas configurações do Creator Hub e elegibilidade do titular. Se a opção estiver desligada ou faltar memória, o cliente carrega versões simplificadas. As vistas no Blender são referências de produção. O vento, o material da água, a neblina e a iluminação são recalculados pelo Roblox.

A vara e os peixes têm animação local. O rig de controle do Blender exporta dez curvas para os ombros, o tronco e a vara. O jogo combina essas curvas com Motor6D e a locomoção padrão R6 ou R15. A natação e a flexão da cauda são procedurais. A vara usa inclinação no modo reduzido. As malhas compartilhadas têm a mesma fase de deformação por espécie.

A versão instalada usa efeitos nativos filtrados, com sons alternativos para aves e insetos. O banco de som original Sons.ogg é uma gravação de produção separada sem ID publicado. Para integrar o banco após envio e aprovação pelo Roblox, configure o atributo RecordingId no módulo Audio com o ID autorizado.

## Testes

Execute os comandos do workflow lake.yml. A suíte de Luau testa 200 sessões de pesca por espécie, seleção ecológica, cancelamento, lotação, venda e registros. O teste de persistência injeta perda de conexão e disputa de sessão. Os dois avisos de gravação são esperados nesse ensaio. O Lune lê o arquivo compilado, executa a construção com WriteVoxels simulado e instancia os modelos alternativos. O teste depende da extração em tests/check.py. O MicroProfiler pode inspecionar os marcadores Basin voxels e Plant distances.

Na bancada local foram avaliados 1.424.896 voxels. Montagem da vegetação e malhas, quantidade de instâncias na rota alternativa, streaming, custo de partículas e conexão com dois jogadores precisam de medição no cliente. Não há teste de FPS do Galaxy S24 Ultra nem confirmação de qualidade em aparelhos de entrada.
