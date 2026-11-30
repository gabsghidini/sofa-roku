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

O modo desenvolvedor e o que deixa instalar o app Sofa no Roku. Voce so faz isso uma vez, e nao
muda nada no uso normal do Roku (Netflix, YouTube etc. continuam iguais). Use o **controle remoto de
verdade** do Roku (o aplicativo de celular pode nao aceitar a sequencia).

**Passo a passo**

1. Ligue a TV e va para a **tela inicial do Roku** (a que mostra os canais). Precisa estar nela.
2. No controle, aperte **rapido e sem pausa**, nesta ordem:
   - **Home** (botao da casinha) **3 vezes**
   - **Seta pra cima** **2 vezes**
   - **Seta pra direita**, **esquerda**, **direita**, **esquerda**, **direita**
3. Abre a tela **Developer Settings** (Configuracoes do desenvolvedor). Se nao abrir, veja a tabela
   "Se a sequencia nao funcionar" logo abaixo.
4. Selecione **Enable installer and restart** e aperte OK.
5. Vai aparecer o contrato de licenca. Va ate o fim (seta pra baixo) e selecione **I Agree**.
6. Na tela seguinte, escolha **Create a webserver password** e digite uma senha (so letras e numeros,
   por exemplo `sofa1234`). **Anote essa senha**, voce vai usar no passo 3.
7. Selecione **Set password and reboot**. O Roku reinicia sozinho (leva cerca de 1 minuto).
8. Quando voltar, repita a sequencia do passo 2 para abrir a tela do desenvolvedor de novo. Ela mostra
   o endereco do seu Roku, algo como `http://192.168.0.30`. **Anote esse IP.**
   - Outro jeito de ver o IP: Configuracoes, Rede, Sobre.
9. Aperte **Voltar** para sair da tela. O Roku ja esta pronto.

**Se a sequencia nao funcionar**

| Sintoma | O que fazer |
|---|---|
| A tela nao abre | Va pra tela inicial e tente de novo mais **rapido**. Aperte os botoes sem pausar entre eles. |
| Abre outra tela (menu, busca) | Voce estava fora da tela inicial. Aperte Home uma vez, espere carregar e recomece. |
| Nao tem botao Home com casinha | Use o botao que leva a tela inicial dos canais. Em alguns controles ele e so uma casa sem texto. |
| Controle de celular nao funciona | Use o controle fisico. Se so tiver o celular, peça emprestado ou compre um controle simples. |
| "Enable installer" nao aparece | O Roku pode estar desatualizado. Va em Configuracoes, Sistema, Atualizacao do sistema, e atualize. |

**Pra desligar depois:** abra a mesma tela do desenvolvedor e escolha **Disable developer mode**.
O Sofa deixa de funcionar e e preciso instalar de novo se ligar outra vez.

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

- Na home, a linha **Continuar assistindo** mostra os titulos que voce comecou, inclusive em outros
  aparelhos. O Sofa grava na sua conta Stremio o ponto onde voce parou (a cada 30 s, ao pausar e ao sair).
  Ao abrir uma serie por essa linha, ela ja cai no **ultimo episodio visto** (marcado "continuar") e o
  video **retoma do ponto salvo**.
- **Cima** na home: buscar filme ou serie.
- Series: escolha a **temporada**, depois o episodio. Ao percorrer os episodios, aparecem a **imagem**,
  a **data** e a **sinopse** de cada um. **Voltar** nos episodios volta pras temporadas.
- Escolha um titulo, depois um stream. Prefira os de **mais seeds** e 1080p ou menos.
- Na tela de espera, acompanhe a barra de progresso e aguarde o aviso verde **"Pode assistir sem travar"**.
  Aperte **OK** (botao "Assistir agora") quando quiser comecar.
- Durante o filme: **Play/OK** pausa (e o Sofa continua baixando o filme a frente enquanto voce espera), **Esquerda/Direita** pulam 10 s,
  **⏪/⏩** pulam 30 s, **\*** abre audio e legenda.
- Na home, **\*** abre as configuracoes: servidor, **audio e legenda preferidos** (o Sofa escolhe sozinho
  a faixa no seu idioma quando existir), trocar de conta, **Diagnostico** e **Ajuda**.
- A versao do app aparece no titulo das configuracoes (ex: `Sofa v0.2.0`).

## Problemas comuns

| Sintoma | O que fazer |
|---|---|
| "Nao conectou" no teste | Confira o IP, se o Stremio Service esta aberto, e se Roku e computador estao no mesmo Wi-Fi. |
| Nenhum stream aparece | Sua conta precisa ter um addon de streams instalado no Stremio. |
| "Sem peers" ou erro ao abrir | Torrent sem seeds. Volte e escolha outro stream da lista. |
| Trava no meio do filme | A internet nao acompanha. Pause e espere o buffer encher, ou escolha 720p. |
| Video converte devagar | O formato nao e suportado pelo Roku e o computador esta convertendo. Computador fraco sofre. |
| O servidor parou de responder (filme nao abre, "Nao conectou") | O Stremio Service pode ter travado. Feche o programa no computador (icone perto do relogio), abra de novo e use **Testar conexao** nas configuracoes. |
| Algo deu errado e voce quer pedir ajuda | Va em Configuracoes, **Diagnostico**, e mande um print da tela. Ela mostra versao, servidor e o ultimo erro. |
| O IP do computador mudou | Digite o novo IP nas Configuracoes. O ideal e reservar o IP no roteador. |

## Avisos

- O IP do computador fica exposto pros outros usuarios do torrent. Considere uma VPN nele.
- Use so conteudo que voce tem direito de assistir. Os addons que voce instala no Stremio sao de sua responsabilidade.
- Se o Roku for desligado do modo desenvolvedor ou restaurado de fabrica, e preciso instalar de novo.
