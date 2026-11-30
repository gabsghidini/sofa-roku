sub init()
    m.list = m.top.findNode("list")
    m.status = m.top.findNode("status")
    m.top.findNode("title").text = "Sofa  v" + appVersion()
    m.tasks = []
    m.list.observeField("itemSelected", "onSelect")
    m.top.observeField("focusedChild", "onFocusChange")
    buildList()
end sub

sub onFocusChange()
    if m.top.hasFocus() then m.list.setFocus(true)
end sub

sub onRefresh()
    m.status.text = ""
    buildList()
end sub

sub buildList()
    server = regRead("server")
    if server = "" then server = "(nao configurado)"
    c = CreateObject("roSGNode", "ContentNode")
    addItem(c, "Servidor:  " + server)
    addItem(c, "Testar conexao com o servidor")
    addItem(c, "Audio preferido:  " + prefName(regRead("prefAudio")))
    addItem(c, "Legenda automatica:  " + prefName(regRead("prefSub")))
    if regRead("authKey") <> ""
        addItem(c, "Conta:  " + regRead("email") + "  (sair)")
    else
        addItem(c, "Entrar numa conta Stremio")
    end if
    addItem(c, "Diagnostico")
    addItem(c, "Ajuda")
    addItem(c, "Voltar")
    m.list.content = c
end sub

sub addItem(c as object, title as string)
    n = c.createChild("ContentNode")
    n.title = title
end sub

sub onSelect()
    i = m.list.itemSelected
    if i = 0
        editServer()
    else if i = 1
        testServer()
    else if i = 2
        regWrite("prefAudio", nextPref(regRead("prefAudio")))
        refreshKeepingFocus(i)
    else if i = 3
        regWrite("prefSub", nextPref(regRead("prefSub")))
        refreshKeepingFocus(i)
    else if i = 4
        regDelete("authKey")
        regDelete("skip")
        m.top.done = "login"
    else if i = 5
        showDiagnostics()
    else if i = 6
        showHelp()
    else
        m.top.done = "home"
    end if
end sub

sub refreshKeepingFocus(i as integer)
    buildList()
    m.list.jumpToItem = i
end sub

sub editServer()
    d = CreateObject("roSGNode", "StandardKeyboardDialog")
    d.title = "IP do servidor (ex: 192.168.0.20)"
    d.text = regRead("server")
    d.buttons = ["Salvar", "Cancelar"]
    d.observeFieldScoped("buttonSelected", "onServerDialog")
    m.dlg = d
    m.top.getScene().dialog = d
end sub

sub onServerDialog()
    pressed = m.dlg.buttonSelected
    text = m.dlg.text
    m.dlg.close = true
    if pressed <> 0 then return
    url = normalizeServer(text)
    if url = ""
        regDelete("server")
        m.status.text = "Servidor removido."
    else
        regWrite("server", url)
        m.status.text = "Salvo: " + url + ". Toque em Testar conexao."
    end if
    buildList()
end sub

sub testServer()
    server = serverBase()
    if server = ""
        m.status.text = "Configure o servidor primeiro."
        return
    end if
    m.status.text = "Testando " + server + " ..."
    t = CreateObject("roSGNode", "HttpTask")
    t.url = server + "/settings"
    t.observeField("result", "onTest")
    m.tasks = [t]
    t.control = "RUN"
end sub

sub onTest(event as object)
    d = event.getData()
    if d.error <> invalid
        msg = "Nao conectou (" + d.error + "). Confira o IP, se o Stremio Service esta aberto e se o Roku e o computador estao na mesma rede."
        logError("teste de conexao: " + d.error)
        m.status.text = msg
    else
        v = ""
        if d.values <> invalid and d.values.serverVersion <> invalid then v = " (versao " + d.values.serverVersion + ")"
        m.status.text = "Conectado ao servidor Stremio" + v + ". Tudo certo."
    end if
end sub

sub showDiagnostics()
    server = regRead("server")
    if server = "" then server = "nao configurado"
    conta = "sem login"
    if regRead("authKey") <> "" then conta = regRead("email")
    lastErr = regRead("lasterror")
    if lastErr = "" then lastErr = "nenhum"
    showDialog("Diagnostico", [
        "Sofa v" + appVersion(),
        "Roku: " + deviceSummary(),
        "Servidor: " + server,
        "Conta: " + conta,
        "Audio preferido: " + prefName(regRead("prefAudio")) + "   Legenda: " + prefName(regRead("prefSub")),
        "Ultimo erro: " + lastErr
    ])
end sub

sub showHelp()
    showDialog("Ajuda", [
        "Home: Cima abre a busca, OK abre o titulo, * abre estas configuracoes.",
        "Streams: Esquerda muda a qualidade, Direita muda a ordem, * muda o minimo de seeds.",
        "Espera: aguarde o aviso verde e aperte OK para assistir.",
        "Filme: Play/OK pausa, setas pulam 10 s, rewind e fast forward pulam 30 s, * abre audio e legenda.",
        "Se travar: pause e espere o buffer encher, ou escolha um stream com mais seeds."
    ])
end sub

sub showDialog(title as string, lines as object)
    d = CreateObject("roSGNode", "StandardMessageDialog")
    d.title = title
    d.message = lines
    d.buttons = ["OK"]
    d.observeFieldScoped("buttonSelected", "onInfoClose")
    m.info = d
    m.top.getScene().dialog = d
end sub

sub onInfoClose()
    m.info.close = true
end sub
