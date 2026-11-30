sub init()
    m.login = m.top.findNode("login")
    m.home = m.top.findNode("home")
    m.detail = m.top.findNode("detail")
    m.streams = m.top.findNode("streams")
    m.player = m.top.findNode("player")
    m.settings = m.top.findNode("settings")
    m.setupShown = false
    m.dirty = false
    m.login.observeField("done", "onLoginDone")
    m.home.observeField("selected", "onSelected")
    m.detail.observeField("play", "onPlay")
    m.streams.observeField("picked", "onPicked")
    m.player.observeField("closed", "onPlayerClosed")
    m.settings.observeField("done", "onSettingsDone")
    if regRead("authKey") <> "" or regRead("skip") <> ""
        showHome()
    else
        showLogin()
    end if
end sub

' Deep link do Roku (contentId): abre direto um titulo ou as configuracoes.
sub onDeeplink()
    id = m.top.deeplink
    ' "streams:movie/tt..." abre a lista de streams; "gate:<infoHash>" abre a tela de espera do torrent
    if Left(id, 8) = "streams:"
        target = Mid(id, 9)
        showStreams({ id: target, title: target, lib: invalid })
        return
    else if Left(id, 5) = "gate:"
        m.view = "player"
        m.player.stream = { title: "Sintel", kind: "movie", id: "tt1727587", runtime: 15, stream: { infoHash: Mid(id, 6) } }
        hideAll()
        m.player.visible = true
        m.player.setFocus(true)
        return
    end if
    if id = "settings"
        showSettings()
    else if id.Instr("/") > 0
        showDetail(id)
    end if
end sub

sub hideAll()
    m.login.visible = false
    m.home.visible = false
    m.detail.visible = false
    m.streams.visible = false
    m.player.visible = false
    m.settings.visible = false
end sub

sub showLogin()
    m.view = "login"
    hideAll()
    m.login.visible = true
    m.login.setFocus(true)
end sub

sub showHome()
    ' primeira vez: sem servidor configurado, abre as configuracoes antes da home
    if regRead("server") = "" and not m.setupShown
        m.setupShown = true
        showSettings()
        return
    end if
    m.view = "home"
    if m.dirty
        m.dirty = false
        m.home.refresh = true
    end if
    if regRead("authKey") <> ""
        m.home.userLabel = "Conectado: " + regRead("email")
    else
        m.home.userLabel = "Sem login"
    end if
    hideAll()
    m.home.visible = true
    m.home.setFocus(true)
end sub

sub showSettings()
    m.view = "settings"
    m.settings.refresh = true
    hideAll()
    m.settings.visible = true
    m.settings.setFocus(true)
end sub

sub showDetail(id as string)
    m.view = "detail"
    m.detail.item = id
    hideAll()
    m.detail.visible = true
    m.detail.setFocus(true)
end sub

sub backToDetail()
    m.view = "detail"
    hideAll()
    m.detail.visible = true
    m.detail.setFocus(true)
end sub

sub showStreams(target as object)
    m.view = "streams"
    m.streams.target = target
    hideAll()
    m.streams.visible = true
    m.streams.setFocus(true)
end sub

sub onLoginDone()
    showHome()
end sub

sub onSettingsDone()
    if m.settings.done = "login"
        showLogin()
    else
        showHome()
    end if
end sub

sub onSelected()
    showDetail(m.home.selected)
end sub

sub onPlay()
    showStreams(m.detail.play)
end sub

sub onPicked()
    m.view = "player"
    m.player.stream = m.streams.picked
    hideAll()
    m.player.visible = true
    m.player.setFocus(true)
end sub

sub backToStreams()
    m.dirty = true
    m.player.stop = true
    m.view = "streams"
    hideAll()
    m.streams.visible = true
    m.streams.setFocus(true)
end sub

sub onPlayerClosed()
    backToStreams()
end sub

function onKeyEvent(key as string, press as boolean) as boolean
    if not press then return false
    if key = "back"
        if m.view = "player"
            backToStreams()
            return true
        else if m.view = "streams"
            backToDetail()
            return true
        else if m.view = "detail"
            showHome()
            return true
        else if m.view = "settings"
            showHome()
            return true
        end if
    end if
    if key = "options" and m.view = "home"
        showSettings()
        return true
    end if
    return false
end function
