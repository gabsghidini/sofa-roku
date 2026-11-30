# Sofa: Stremio no Roku

App pra assistir com a sua conta Stremio no Roku. Mostra catalogo e busca, lista os streams dos seus addons
(ordenados por seeds), deixa esperar o buffer e escolher audio e legenda.

> Projeto independente, sem ligacao com o Stremio. Precisa de uma conta Stremio e do Stremio Service,
> que sao produtos deles. O arquivo `sofa-roku.zip` fica na aba **Releases** deste repositorio.

## Como funciona

```
Roku (app Sofa)  ->  computador da sua casa (Stremio Service)  ->  internet / torrents
```

O Roku nao baixa torrent sozinho. Ele pede o video pro **Stremio Service**, um programa gratis do
Stremio que roda no computador e converte o torrent em video pro Roku. O computador precisa ficar
**ligado e na mesma rede Wi-Fi do Roku** enquanto voce assiste.

## Instalacao (uma vez so)

### 1. No computador: instalar o servidor
1. Baixe o **Stremio Service** (oficial, gratis) em https://github.com/Stremio/stremio-service/releases/latest
   - **Windows:** baixe `stremio-service-windows.zip`, extraia a pasta num lugar fixo (ex: `Documentos\StremioService`)
     e de dois cliques em `stremio-service.exe`. Nao tem instalador.
   - **Mac:** baixe `StremioService.dmg`, arraste pra Aplicativos e abra. Se o Mac bloquear, clique com o
     botao direito no app e escolha **Abrir**.
2. Deixe o programa aberto. Ele roda em segundo plano (icone perto do relogio, ou na barra de menu do Mac).
3. Descubra o IP do computador na rede:
   - Windows: abra o Prompt de Comando e digite `ipconfig`. Procure "Endereco IPv4" (algo como `192.168.0.20`).
   - Mac: Ajustes do Sistema, Wi-Fi, Detalhes, e veja o "Endereco IP".
4. Se o Windows perguntar sobre o firewall, marque **Redes privadas** e permita o acesso.
5. **Nao deixe o computador entrar em suspensao** enquanto assiste. Se ele dormir, o filme para.

### 2. No Roku: ligar o modo desenvolvedor
1. Com o controle do Roku, aperte na ordem: **Home 3 vezes, Cima 2 vezes, Direita, Esquerda, Direita, Esquerda, Direita**.
2. Na tela que abrir, ative o modo desenvolvedor, aceite os termos e crie uma **senha** (anote).
3. Anote o **IP do Roku** que aparece na tela (ou em Configuracoes, Rede, Sobre).

### 3. Instalar o app no Roku
1. No navegador de um computador ou celular na **mesma rede**, abra `http://IP-DO-ROKU` (ex: `http://192.168.0.30`).
2. Usuario: `rokudev`. Senha: a que voce criou.
3. Clique em **Upload**, escolha o arquivo `sofa-roku.zip` e clique em **Install**.
4. O app **Sofa** aparece na lista de canais do Roku.

### 4. Configurar o app
1. Abra o Sofa. Na primeira vez ele abre as **Configuracoes**.
2. Escolha **Servidor** e digite o IP do computador (ex: `192.168.0.20`).
3. Escolha **Testar conexao**. Tem que aparecer "Conectado ao servidor Stremio".
4. Volte e entre com o **email e a senha da sua conta Stremio** (crie uma gratis em https://web.strem.io).

## Usando

- **Cima** na home: buscar filme ou serie.
- Escolha um titulo, depois um stream. Prefira os de **mais seeds** e 1080p ou menos.
- Na tela de espera, aguarde o aviso verde **"Pode assistir sem travar"** e aperte **OK**.
- Durante o filme: **Play/OK** pausa (o download continua), **Esquerda/Direita** pulam 10 s,
  **⏪/⏩** pulam 30 s, **\*** abre audio e legenda.
- Na home, **\*** abre as configuracoes.

## Problemas comuns

| Sintoma | O que fazer |
|---|---|
| "Nao conectou" no teste | Confira o IP, se o Stremio Service esta aberto, e se Roku e computador estao no mesmo Wi-Fi. |
| Nenhum stream aparece | Sua conta precisa ter um addon de streams instalado no Stremio. |
| "Sem peers" ou erro ao abrir | Torrent sem seeds. Volte e escolha outro stream da lista. |
| Trava no meio do filme | A internet nao acompanha. Pause e espere o buffer encher, ou escolha 720p. |
| Video converte devagar | O formato nao e suportado pelo Roku e o computador esta convertendo. Computador fraco sofre. |
| O IP do computador mudou | Digite o novo IP nas Configuracoes. O ideal e reservar o IP no roteador. |

## Avisos

- O IP do computador fica exposto pros outros usuarios do torrent. Considere uma VPN nele.
- Use so conteudo que voce tem direito de assistir. Os addons que voce instala no Stremio sao de sua responsabilidade.
- Se o Roku for desligado do modo desenvolvedor ou restaurado de fabrica, e preciso instalar de novo.
