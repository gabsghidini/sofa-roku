sub init()
    m.list = m.top.findNode("list")
    m.status = m.top.findNode("status")
    m.email = regRead("email")
    m.pass = ""
    m.tasks = []
    m.list.observeField("itemSelected", "onSelect")
    m.top.observeField("focusedChild", "onFocusChange")
    refresh()
end sub

sub onFocusChange()
    if m.top.hasFocus() then m.list.setFocus(true)
end sub

sub refresh()
    c = CreateObject("roSGNode", "ContentNode")
    addItem(c, "Email: " + m.email)
    addItem(c, "Senha: " + String(Len(m.pass), "*"))
    addItem(c, "Entrar")
    addItem(c, "Continuar sem login")
    m.list.content = c
end sub

sub addItem(c as object, title as string)
    n = c.createChild("ContentNode")
    n.title = title
end sub

sub onSelect()
    i = m.list.itemSelected
    if i = 0
        editField("email")
    else if i = 1
        editField("pass")
    else if i = 2
        doLogin()
    else if i = 3
        regWrite("skip", "1")
        m.top.done = "skip"
    end if
end sub

sub editField(which as string)
    d = CreateObject("roSGNode", "StandardKeyboardDialog")
    m.field = which
    if which = "email"
        d.title = "Email"
        d.text = m.email
    else
        d.title = "Senha"
        d.text = m.pass
        d.textEditBox.secureMode = true
    end if
    d.buttons = ["OK", "Cancelar"]
    d.observeFieldScoped("buttonSelected", "onDialogButton")
    m.dlg = d
    m.top.getScene().dialog = d
end sub

sub onDialogButton()
    if m.dlg.buttonSelected = 0
        if m.field = "email"
            m.email = m.dlg.text
        else
            m.pass = m.dlg.text
        end if
    end if
    m.dlg.close = true
    refresh()
end sub

sub doLogin()
    if m.email = "" or m.pass = ""
        m.status.text = "Preencha email e senha."
        return
    end if
    m.status.text = "Entrando..."
    t = CreateObject("roSGNode", "HttpTask")
    t.url = "https://api.strem.io/api/login"
    t.body = FormatJson({ type: "Login", email: m.email, password: m.pass, facebook: false })
    t.observeField("result", "onLoginResult")
    m.tasks.push(t)
    t.control = "RUN"
end sub

sub onLoginResult(event as object)
    data = event.getData()
    if data.result <> invalid and data.result.authKey <> invalid
        regWrite("authKey", data.result.authKey)
        regWrite("email", m.email)
        regDelete("skip")
        m.pass = ""
        m.status.text = ""
        refresh()
        m.top.done = "login"
        return
    end if
    msg = "Falha no login."
    if data.error <> invalid
        if type(data.error) = "roAssociativeArray" and data.error.message <> invalid
            msg = data.error.message
        else if type(data.error) = "roString"
            msg = data.error
        end if
    end if
    m.status.text = msg
end sub
