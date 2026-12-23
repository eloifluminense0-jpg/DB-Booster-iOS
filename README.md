# DB Booster iOS — base de desenvolvimento

Projeto Theos para iOS, destinado a um painel flutuante de configuração do macro no MamoBall.

## Estado atual

Esta primeira versão prepara a estrutura do tweak e a interface UIKit:
- botão flutuante visível;
- painel de configuração;
- gesto de três dedos no botão flutuante para abrir/fechar o painel;
- controles de duração do toque e intervalo entre ações.

**Ainda não executa o macro dentro do jogo.** A integração com os métodos de entrada do MamoBall precisa ser validada separadamente para a versão exata do jogo. O controle de duração/intervalo não deve ser apresentado como potência física real da bola.

## Compilar

O repositório inclui um workflow do GitHub Actions para compilar em runner macOS. Abra **Actions**, execute **Build DB Booster iOS** e baixe o artefato quando a compilação terminar.

## Requisitos

- Theos e SDK iOS;
- arquitetura arm64;
- assinatura e instalação no dispositivo feitas separadamente.

Este projeto não implementa ocultação de interface, bypass de anti-cheat nem alteração forçada de cooldowns internos do jogo.
