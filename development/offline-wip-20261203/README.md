# Dinheiro offline: trabalho em andamento

NÃO integrado ao jogo. NÃO usar os protótipos em produção.

ALERTA: OfflineProfile.module.lua tem falha reproduzida: uma coleta com timeout após gravação pode perder moedas numa tentativa posterior. Uma sessão com lease expirada pode parecer ativa. É necessário corrigir falhas ambíguas e bloquear ações inseguras antes de integrar.

GiftLedger.module.lua é um protótipo de transferência recuperável. Sua segurança depende de um adaptador de perfil transacional com lease e proteção contra snapshots obsoletos. Ainda não conectado aos presentes existentes.

Falta salvar progresso, integrar montanha e coleta na base e testar reconexões, erros de DataStore, encerramento e presentes no Roblox Studio. Testes isolados simulados não comprovam funcionamento no Roblox.