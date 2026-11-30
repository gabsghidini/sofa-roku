sub init()
    m.list = m.top.findNode("list")
    m.status = m.top.findNode("status")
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
    if regRead("authKey") <> ""
        addItem(c, "Conta:  " + regRead("email") + "  (sair)")
    else
        addItem(c, "Entrar numa conta Stremio")
    end if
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
        regDelete("authKey")
        regDelete("skip")
        m.top.done = "login"
    else
        m.top.done = "home"
    end if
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
        m.status.text = "Nao conectou (" + d.error + "). Confira o IP, se o Stremio Service esta aberto e se o Roku e o computador estao na mesma rede."
    else
        v = ""
        if d.values <> invalid and d.values.serverVersion <> invalid then v = " (versao " + d.values.serverVersion + ")"
        m.status.text = "Conectado ao servidor Stremio" + v + ". Tudo certo."
    end if
end sub
