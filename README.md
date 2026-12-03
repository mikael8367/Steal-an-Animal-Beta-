# Roube um Meme Remasterizado

Projeto Roblox gerenciado pelo GitHub usando **Rojo**. O repositório é a fonte dos scripts e da estrutura mapeada para o Roblox.

## Estrutura

```
.
├── .github/workflows/publish-roblox.yml
├── src/
│   ├── client/
│   ├── server/
│   ├── shared/
│   ├── StarterGui/
│   └── Workspace/
├── default.project.json
└── rokit.toml
```

## Fluxo de publicação

1. Edite os arquivos do projeto e envie as alterações para a branch `main`.
2. Abra **Actions → Publicar no Roblox**.
3. Clique em **Run workflow**.
4. Selecione `yes` em `confirm_publish` e execute.
5. O workflow instala o Rojo, gera `build/game.rbxlx`, valida o XML e publica o arquivo no Roblox Open Cloud.
6. O workflow verifica o código HTTP e a resposta da API antes de marcar a execução como concluída.

O workflow **não publica automaticamente em cada commit**. A publicação é sempre manual.

## Proteção contra publicar um projeto vazio

O repositório começou vazio. A estrutura atual é apenas um esqueleto Rojo e **não contém o mapa, modelos, interfaces ou mecânicas atuais do jogo**. Para evitar substituir seu jogo publicado por esse esqueleto, o job de publicação exige um arquivo chamado `PUBLISH_READY` na raiz.

**Não crie esse arquivo ainda.** Primeiro importe para `src/` todo o conteúdo que deve existir no jogo, confira o mapeamento em `default.project.json`, faça o build e teste o resultado no Roblox Studio. Só depois de confirmar que o projeto representa o jogo completo, crie `PUBLISH_READY` com uma breve confirmação. O build de validação pode ser executado sem esse arquivo; somente a publicação fica bloqueada.

## Configuração obrigatória (uma vez)

No GitHub, abra **Settings → Secrets and variables → Actions → New repository secret** e adicione:

| Secret | Valor |
|---|---|
| `ROBLOX_API_KEY` | Chave Open Cloud do Roblox |
| `ROBLOX_UNIVERSE_ID` | ID da experiência (Universe ID) |
| `ROBLOX_PLACE_ID` | ID do lugar que será atualizado (Place ID) |

A chave Open Cloud precisa ter o escopo **`universe-places:write`** e acesso à experiência correta. Restrinja a chave à experiência necessária. Nunca coloque a chave em arquivos do repositório, commits, issues ou mensagens.

## Desenvolvimento pelo celular

Você pode editar os arquivos diretamente pelo aplicativo/site do GitHub. A estrutura usa arquivos de texto JSON, TOML, Lua e YAML; não exige computador para editar o código. O build é executado nos servidores do GitHub Actions.

## Importante sobre o primeiro build

Este commit cria apenas a infraestrutura inicial e scripts mínimos de inicialização. Ele **não recria nem inventa as mecânicas** de "Roube um Meme Remasterizado". Adicione/importa os scripts e recursos reais do jogo antes de publicar uma versão de produção.

O Rojo mapeia os diretórios declarados em `default.project.json`. Recursos binários/instâncias que não estejam representados nesses arquivos precisam ser adicionados ao projeto conforme a necessidade.

## Limitações do publicador

- O workflow atualiza o Place ID configurado; confirme que ele pertence ao Universe ID informado.
- A publicação do arquivo de lugar não reinicia servidores que já estão em execução.
- Alguns tipos de instância/recursos do Roblox podem exigir publicação pelo Studio, conforme as limitações da API Open Cloud.
- O limite de tamanho do arquivo deve respeitar o limite vigente da API Roblox.

## Segurança e preservação

- Nenhum arquivo ou branch existente foi removido.
- O workflow só tem permissão de leitura do conteúdo do repositório.
- A publicação exige execução manual e confirmação explícita.
