' Fases: "prepare" (torrent subindo), "gate" (pronto, esperando o OK do usuario),
' "playing" (tocando ou em buffering) e "error".
sub init()
    m.video = m.top.findNode("video")
    m.title = m.top.findNode("title")
    m.status = m.top.findNode("status")
    m.stats = m.top.findNode("stats")
    m.hint = m.top.findNode("hint")
    m.shade = m.top.findNode("shade")
    m.verdict = m.top.findNode("verdict")
    m.barBg = m.top.findNode("barBg")
    m.barFill = m.top.findNode("barFill")
    m.ctaBg = m.top.findNode("ctaBg")
    m.ctaText = m.top.findNode("ctaText")
    m.gateSince = 0
    m.poll = m.top.findNode("poll")
    m.pbg = m.top.findNode("pbg")
    m.menu = m.top.findNode("menu")
    m.menuBg = m.top.findNode("menuBg")
    m.menuTitle = m.top.findNode("menuTitle")
    m.menuMode = ""
    m.menuData = []
    m.extSubs = []
    m.subTasks = []
    m.prefsApplied = false
    m.menu.observeField("itemSelected", "onMenuSelect")
    m.video.observeField("state", "onVideoState")
    m.poll.observeField("fire", "onPoll")
    m.saveTimer = m.top.findNode("saveTimer")
    m.saveTimer.observeField("fire", "onSaveTick")
    m.saveTasks = []
    m.lastSave = 0
    m.tasks = []
    m.statTasks = []
    m.phase = "prepare"
    m.userPaused = false
    m.fellBack = false
    m.hash = ""
    m.idx = ""
    m.size = 0#
    m.prefetch = invalid
end sub

sub onStream()
    data = m.top.stream
    s = data.stream
    m.fellBack = false
    m.userPaused = false
    m.rawUrl = ""
    m.hash = ""
    m.idx = ""
    m.name = ""
    m.phase = "prepare"
    m.video.control = "stop"
    m.video.visible = false
    m.shade.visible = false
    m.title.text = data.title
    m.stats.text = ""
    m.pbg.uri = ""
    if data.lib <> invalid and data.lib.bg <> invalid then m.pbg.uri = data.lib.bg
    clearBuffer()
    closeMenu()
    m.extSubs = []
    m.prefsApplied = false
    fetchSubtitles(data)
    m.hint.text = "Voltar: cancelar"
    m.status.color = "0x9B82FFFF"
    m.status.text = "Preparando..."
    m.top.setFocus(true)

    if s.infoHash <> invalid and serverBase() = ""
        fail("Servidor nao configurado. Volte para a home e aperte * (configuracoes) para digitar o IP do servidor.")
        return
    end if

    if s.infoHash <> invalid
        input = { base: serverBase(), infoHash: LCase(s.infoHash), sources: s.sources }
        if s.fileIdx <> invalid then input.fileIdx = s.fileIdx
        if data.kind = "series"
            parts = data.id.Split(":")
            if parts.count() = 3
                input.season = parts[1].toInt()
                input.episode = parts[2].toInt()
            end if
        end if
        t = CreateObject("roSGNode", "TorrentTask")
        t.input = input
        t.observeField("status", "onTorrentStatus")
        t.observeField("result", "onTorrentResult")
        m.tasks = [t]
        t.control = "RUN"
    else if s.url <> invalid
        m.rawUrl = s.url
        m.name = s.url
        if s.behaviorHints <> invalid and s.behaviorHints.filename <> invalid then m.name = s.behaviorHints.filename
        load(s.url, guessFormat(m.name), true)
    else
        fail("Este tipo de stream (YouTube/link externo) ainda nao e suportado.")
    end if
end sub

sub onTorrentStatus(event as object)
    if m.phase = "prepare" then m.status.text = event.getData()
end sub

sub onTorrentResult(event as object)
    r = event.getData()
    if r.error <> invalid
        fail(r.error)
        return
    end if
    m.rawUrl = r.url
    m.hash = r.hash
    m.idx = r.idx.toStr()
    m.size = r.size
    m.name = r.name
    ' torrent: deixa o usuario esperar o buffer encher antes de tocar
    load(r.url, guessFormat(r.name), false)
end sub

' Carrega o video. autostart=false deixa na tela de espera (gate) ate o usuario apertar OK.
sub load(url as string, fmt as string, autostart as boolean)
    c = CreateObject("roSGNode", "ContentNode")
    c.url = url
    c.title = m.top.stream.title
    c.streamFormat = fmt
    ' retomada: comeca no ponto salvo da biblioteca (em segundos)
    resume = m.top.stream.resumeMs
    if resume <> invalid and resume > 0 then c.PlayStart = Int(resume / 1000)
    if m.extSubs.count() > 0 then c.SubtitleTracks = m.extSubs
    m.video.content = c
    if autostart
        startPlayback()
    else
        m.phase = "gate"
        m.status.text = "Baixando o inicio do filme. Aperte OK quando quiser comecar."
        m.hint.text = "Voltar: cancelar"
        m.gateSince = CreateObject("roDateTime").AsSeconds()
        m.ctaText.text = "OK   Assistir agora"
        m.ctaBg.visible = true
        m.ctaText.visible = true
        m.video.control = "prebuffer"
        m.poll.control = "start"
        onPoll()
    end if
end sub

sub clearBuffer()
    m.verdict.text = ""
    m.barBg.visible = false
    m.barFill.visible = false
    m.ctaBg.visible = false
    m.ctaText.visible = false
end sub

sub startPlayback()
    m.phase = "playing"
    m.userPaused = false
    clearOverlay()
    m.status.text = "Carregando video..."
    m.video.visible = true
    m.video.control = "play"
    m.poll.control = "start"
    m.saveTimer.control = "start"
end sub

function guessFormat(name as string) as string
    n = LCase(name)
    if Right(n, 5) = ".m3u8" then return "hls"
    if Right(n, 4) = ".mp4" or Right(n, 4) = ".m4v" or Right(n, 4) = ".mov" then return "mp4"
    return "mkv"
end function

sub onVideoState()
    state = m.video.state
    print "[player] video state: "; state; " phase="; m.phase; " "; m.video.errorMsg

    if state = "error"
        handleVideoError()
        return
    end if
    if m.phase <> "playing" then return

    if state = "playing"
        applyPrefs()
        if m.userPaused
            ' o Roku retomou sozinho depois do buffer; mantem a pausa pedida
            m.video.control = "pause"
        else
            m.status.text = ""
            m.title.text = ""
            m.stats.text = ""
            m.shade.visible = false
            clearBuffer()
        end if
    else if state = "buffering"
        if not m.userPaused then m.status.text = "Buffering...  (Play/OK para pausar e esperar)"
    else if state = "paused"
        if m.userPaused then showPausedOverlay()
    else if state = "finished"
        ' o Roku manda "finished" logo apos um erro de formato; so fecha se o filme tocou de verdade
        if m.video.errorMsg <> "" and not m.fellBack
            handleVideoError()
        else if m.video.position > 30
            saveProgress("exit")
            m.top.closed = true
        end if
    end if
end sub

' Aplica o idioma preferido de audio e legenda (Configuracoes) uma vez por video.
sub applyPrefs()
    if m.prefsApplied then return
    audio = m.video.availableAudioTracks
    subs = m.video.availableSubtitleTracks
    if audio = invalid and subs = invalid then return
    m.prefsApplied = true

    prefA = regRead("prefAudio")
    if prefA <> "" and audio <> invalid
        for each tr in audio
            if langMatches(tr.Language, prefA)
                if tr.Track <> m.video.currentAudioTrack then m.video.audioTrack = tr.Track
                exit for
            end if
        end for
    end if

    prefS = regRead("prefSub")
    if prefS <> "" and subs <> invalid
        best = invalid
        for each tr in subs
            if langMatches(tr.Language, prefS)
                ' portugues: a faixa do Brasil (pob, pt-br) ganha das demais
                if best = invalid then best = tr
                if prefS = "por" and isBrazilian(tr.Language) then
                    best = tr
                    exit for
                end if
            end if
        end for
        if best <> invalid
            m.video.subtitleTrack = best.TrackName
            m.video.globalCaptionMode = "On"
        end if
    end if
end sub

sub handleVideoError()
    if not m.fellBack
        m.fellBack = true
        print "[player] formato nao suportado, usando conversao H.264/AAC do servidor"
        m.video.visible = false
        load(transcodeUrl(), "hls", true)
        m.status.text = "Convertendo video (H.264/AAC) pelo servidor... pode levar alguns segundos"
    else
        m.video.visible = false
        fail("Nao foi possivel reproduzir: " + m.video.errorMsg)
    end if
end sub

sub showPausedOverlay()
    m.shade.visible = true
    m.status.color = "0x9B82FFFF"
    m.status.text = "Pausado. O download continua."
    m.hint.text = "Play/OK: continuar     *: audio e legenda     Voltar: sair"
end sub

function transcodeUrl() as string
    media = m.rawUrl
    id = "roku"
    if m.hash <> ""
        ' o servidor le o torrent por localhost, sem passar pela rede
        media = "http://127.0.0.1:11470/" + m.hash + "/" + m.idx
        id = m.hash
    end if
    return serverBase() + "/hlsv2/" + id + "/master.m3u8?mediaURL=" + media.EncodeUriComponent() +"&videoCodecs=h264&audioCodecs=aac&maxAudioChannels=2"
end function

' ---- download a frente enquanto pausado (o servidor so baixa o que alguem le) ----
sub startPrefetch()
    stopPrefetch()
    if m.hash = "" or m.idx = "" or m.size <= 0 then return
    startMB = 0
    dur = m.video.duration
    if dur <= 0 and m.top.stream.runtime <> invalid then dur = m.top.stream.runtime * 60
    if dur > 0
        ' ponto do arquivo onde o video esta, menos uma folga de 2 MB
        startMB = Int((m.video.position / dur) * (m.size / 1048576)) - 2
        if startMB < 0 then startMB = 0
    end if
    t = CreateObject("roSGNode", "PrefetchTask")
    t.input = { url: m.rawUrl, startMB: startMB, sizeMB: Int(m.size / 1048576) }
    m.prefetch = t
    t.control = "RUN"
    print "[prefetch] baixando a frente a partir de "; startMB; " MB"
end sub

sub stopPrefetch()
    if m.prefetch <> invalid
        m.prefetch.control = "STOP"
        m.prefetch = invalid
    end if
end sub

sub fail(msg as string)
    logError(msg)
    stopPrefetch()
    m.saveTimer.control = "stop"
    m.phase = "error"
    m.poll.control = "stop"
    m.video.visible = false
    m.hint.text = "Voltar: lista de streams"
    m.status.color = "0xFFB4B4FF"
    m.status.text = msg
end sub

' ---- estatisticas do torrent (peers, %, velocidade) ----
' Apaga qualquer aviso de cima do video (buffer, veredito, barra, titulo).
sub clearOverlay()
    m.status.text = ""
    m.title.text = ""
    m.stats.text = ""
    m.hint.text = ""
    m.shade.visible = false
    clearBuffer()
end sub

sub onPoll()
    ' rede de seguranca: video tocando de verdade e nenhum aviso pedido, entao limpa a tela
    if m.phase = "playing" and m.video.state = "playing" and not m.userPaused and m.menuMode = ""
        if m.status.text <> "" or m.stats.text <> "" or m.verdict.text <> "" or m.title.text <> "" then clearOverlay()
        return
    end if
    if m.hash = "" or m.idx = "" then return
    if m.phase <> "gate" and not m.userPaused and m.video.state <> "buffering" then return
    t = CreateObject("roSGNode", "HttpTask")
    t.url = serverBase() + "/" + m.hash + "/" + m.idx + "/stats.json"
    t.observeField("result", "onStats")
    m.statTasks = [t]
    t.control = "RUN"
end sub

sub onStats(event as object)
    d = event.getData()
    if d.error <> invalid then return
    ' resposta atrasada: o usuario ja apertou OK e o video esta tocando, nao redesenha o aviso
    if m.phase <> "gate" and not m.userPaused and m.video.state <> "buffering" then return
    peers = 0
    dl = 0#
    speed = 0#
    total = 0#
    if d.peers <> invalid then peers = d.peers
    ' CDbl evita estouro de inteiro de 32 bits (arquivos de varios GB)
    dl = rawNumber(d._raw, "downloaded")
    speed = rawNumber(d._raw, "downloadSpeed")
    total = m.size
    if total <= 0 then total = rawNumber(d._raw, "streamLen")
    txt = peers.toStr() + " peers  |  " + Int(dl / 1048576).toStr() + " MB"
    if total > 0 then txt = Int(dl * 100 / total).toStr() + "% do arquivo  |  " + txt
    txt = txt + "  |  " + Str(Int(speed / 104857.6) / 10.0).Trim() + " MB/s"
    m.stats.text = txt

    ' barra: quanto do arquivo ja foi baixado
    if total > 0
        m.barBg.visible = true
        m.barFill.visible = true
        ' minimo de 14 px: a barra e uma pilula e nao desenha menor que isso
        fillW = Int(640 * dl / total)
        if fillW < 14 then fillW = 14
        m.barFill.width = fillW
    end if

    ' veredito: o download termina antes do filme acabar? (15% de folga)
    ' duracao: a do video (quando o Roku ja leu o cabecalho) ou o runtime do catalogo
    dur = m.video.duration
    if dur <= 0 and m.top.stream.runtime <> invalid then dur = m.top.stream.runtime * 60
    if total > 0 and speed > 0 and dur > 0
        remaining = (total - dl) / speed
        if remaining * 1.15 <= dur
            m.verdict.color = "0x5BE38AFF"
            m.verdict.text = "Pode assistir sem travar"
            m.barFill.uri = "pkg:/images/bar_green.9.png"
            m.ctaText.text = "OK   Assistir agora"
        else
            waitSec = remaining - dur / 1.15
            m.verdict.color = "0xFFD166FF"
            m.verdict.text = "Espere mais ~" + (Int(waitSec / 60) + 1).toStr() + " min para nao travar"
            m.barFill.uri = "pkg:/images/bar_yellow.9.png"
            m.ctaText.text = "OK   Assistir mesmo assim"
        end if
    else if speed <= 0
        ' no comeco o download ainda nao arrancou: isso e normal, nao e erro
        waited = CreateObject("roDateTime").AsSeconds() - m.gateSince
        if total > 0 and dl >= total * 0.995
            m.verdict.color = "0x5BE38AFF"
            m.verdict.text = "Download completo"
            m.barFill.uri = "pkg:/images/bar_green.9.png"
        else if m.phase = "gate" and waited < 15
            m.verdict.color = "0xCCCCCCFF"
            m.verdict.text = "Iniciando o download..."
        else if m.phase = "gate"
            m.verdict.color = "0xFFD166FF"
            m.verdict.text = "Download parado. Se nao andar, tente outro stream."
        else
            m.verdict.color = "0xCCCCCCFF"
            m.verdict.text = "Aguardando novos dados..."
        end if
    else
        m.verdict.color = "0xCCCCCCFF"
        m.verdict.text = "Calculando o tempo de espera..."
    end if
end sub

' ---- controle remoto ----
function onKeyEvent(key as string, press as boolean) as boolean
    if not press then return false

    ' menu aberto: Voltar sobe um nivel, * fecha; o resto fica com a lista
    if m.menuMode <> ""
        if key = "back"
            if m.menuMode = "root" then closeMenu() else openMenu("root")
            return true
        else if key = "options"
            closeMenu()
            return true
        end if
        return false
    end if

    if key = "options" and m.phase = "playing"
        openMenu("root")
        return true
    end if

    if m.phase = "gate"
        if key = "OK" or key = "play"
            startPlayback()
            return true
        end if
        return false
    end if

    if m.phase <> "playing" then return false

    if key = "play" or key = "OK"
        if m.userPaused
            m.userPaused = false
            m.shade.visible = false
            m.status.text = ""
            m.title.text = ""
            m.stats.text = ""
            m.hint.text = ""
            clearBuffer()
            stopPrefetch()
            m.video.control = "resume"
        else
            m.userPaused = true
            m.video.control = "pause"
            saveProgress("pause")
            showPausedOverlay()
            startPrefetch()
            onPoll()
        end if
        return true
    else if key = "right"
        seekBy(10)
        return true
    else if key = "left"
        seekBy(-10)
        return true
    else if key = "fastforward"
        seekBy(30)
        return true
    else if key = "rewind"
        seekBy(-30)
        return true
    end if
    return false
end function

sub seekBy(seconds as integer)
    target = m.video.position + seconds
    if target < 0 then target = 0
    m.video.seek = target
end sub

' ---- legendas externas (addons com recurso "subtitles") ----
sub fetchSubtitles(data as object)
    authKey = regRead("authKey")
    if authKey = "" then return
    m.subKind = data.kind
    m.subId = data.id
    t = CreateObject("roSGNode", "HttpTask")
    t.url = "https://api.strem.io/api/addonCollectionGet"
    t.body = FormatJson({ type: "AddonCollectionGet", authKey: authKey, update: true })
    t.observeField("result", "onSubAddons")
    m.subTasks = [t]
    t.control = "RUN"
end sub

sub onSubAddons(event as object)
    data = event.getData()
    if data.result = invalid or data.result.addons = invalid then return
    for each addon in data.result.addons
        if addon.manifest <> invalid and addon.transportUrl <> invalid
            if addonSupports(addon.manifest, "subtitles", m.subKind, m.subId)
                t = CreateObject("roSGNode", "HttpTask")
                t.id = addon.manifest.name
                t.url = addonBase(addon) + "subtitles/" + m.subKind + "/" + m.subId + ".json"
                t.observeField("result", "onSubs")
                m.subTasks.push(t)
                t.control = "RUN"
            end if
        end if
    end for
end sub

sub onSubs(event as object)
    addonName = event.getRoSGNode().id
    data = event.getData()
    if data.subtitles = invalid then return
    perLang = {}
    for each s in data.subtitles
        if s.url <> invalid and s.lang <> invalid and m.extSubs.count() < 40
            n = 0
            if perLang.DoesExist(s.lang) then n = perLang[s.lang]
            if n < 3
                perLang[s.lang] = n + 1
                m.extSubs.push({
                    Language: s.lang,
                    TrackName: s.url,
                    Description: langName(s.lang) + " (" + addonName + ")"
                })
            end if
        end if
    end for
    print "[subs] "; addonName; " -> "; m.extSubs.count(); " legendas no total"
end sub

' ---- menu de audio e legenda ----
sub openMenu(mode as string)
    m.menuMode = mode
    m.menuData = []
    items = []

    if mode = "root"
        m.menuTitle.text = "Audio e legenda"
        items.push("Faixa de audio:  " + currentAudioName())
        items.push("Legenda:  " + currentSubtitleName())
        items.push("Fechar")
    else if mode = "audio"
        m.menuTitle.text = "Faixa de audio"
        tracks = m.video.availableAudioTracks
        if tracks <> invalid
            for each tr in tracks
                label = audioLabel(tr)
                if tr.Track = m.video.currentAudioTrack then label = "> " + label
                items.push(label)
                m.menuData.push(tr)
            end for
        end if
        if items.count() = 0 then items.push("(este video tem so uma faixa)")
    else if mode = "subs"
        m.menuTitle.text = "Legenda"
        off = "Desligada"
        if m.video.globalCaptionMode <> "On" then off = "> " + off
        items.push(off)
        m.menuData.push(invalid)
        tracks = m.video.availableSubtitleTracks
        if tracks <> invalid
            for each tr in tracks
                label = tr.Description
                if label = invalid or label = "" then label = langName(tr.Language)
                if m.video.globalCaptionMode = "On" and tr.TrackName = m.video.currentSubtitleTrack then label = "> " + label
                items.push(label)
                m.menuData.push(tr)
            end for
        end if
        if items.count() = 1 then items.push("(nenhuma legenda encontrada)")
    end if

    c = CreateObject("roSGNode", "ContentNode")
    for each it in items
        n = c.createChild("ContentNode")
        n.title = it
    end for
    m.menu.content = c
    m.menuBg.visible = true
    m.menuTitle.visible = true
    m.menu.visible = true
    m.menu.setFocus(true)
end sub

sub closeMenu()
    m.menuMode = ""
    m.menuBg.visible = false
    m.menuTitle.visible = false
    m.menu.visible = false
    m.top.setFocus(true)
end sub

function currentAudioName() as string
    tracks = m.video.availableAudioTracks
    if tracks <> invalid
        for each tr in tracks
            if tr.Track = m.video.currentAudioTrack then return audioLabel(tr)
        end for
    end if
    return "padrao"
end function

' Nome da faixa: o do arquivo quando e descritivo; senao o idioma por extenso
function audioLabel(tr as object) as string
    name = tr.Name
    if name = invalid or name = "" or LCase(name) = LCase(tr.Language) then return langName(tr.Language)
    return name
end function

function currentSubtitleName() as string
    if m.video.globalCaptionMode <> "On" then return "desligada"
    tracks = m.video.availableSubtitleTracks
    if tracks <> invalid
        for each tr in tracks
            if tr.TrackName = m.video.currentSubtitleTrack
                if tr.Description <> invalid and tr.Description <> "" then return tr.Description
                return langName(tr.Language)
            end if
        end for
    end if
    return "ligada"
end function

sub onMenuSelect()
    i = m.menu.itemSelected
    if m.menuMode = "root"
        if i = 0
            openMenu("audio")
        else if i = 1
            openMenu("subs")
        else
            closeMenu()
        end if
    else if m.menuMode = "audio"
        if i < m.menuData.count()
            m.video.audioTrack = m.menuData[i].Track
            closeMenu()
        end if
    else if m.menuMode = "subs"
        if i = 0
            m.video.globalCaptionMode = "Off"
            closeMenu()
        else if i < m.menuData.count()
            m.video.subtitleTrack = m.menuData[i].TrackName
            m.video.globalCaptionMode = "On"
            closeMenu()
        end if
    end if
end sub

' ---- grava onde o usuario parou (biblioteca da conta Stremio) ----
sub onSaveTick()
    if m.phase = "playing" and m.video.state = "playing" then saveProgress("tick")
end sub

sub saveProgress(reason as string)
    authKey = regRead("authKey")
    lib = m.top.stream.lib
    if authKey = "" or lib = invalid then return
    position = m.video.position
    duration = m.video.duration
    if duration <= 0 and m.top.stream.runtime <> invalid then duration = m.top.stream.runtime * 60
    ' menos de 20 s assistidos nao vira "continuar assistindo"
    if position < 20 or duration <= 0 then return
    ' tick e pausa nao disparam em rajada; a saida sempre grava
    now = CreateObject("roDateTime").AsSeconds()
    if reason <> "exit" and now - m.lastSave < 10 then return
    m.lastSave = now

    t = CreateObject("roSGNode", "LibraryTask")
    t.input = {
        authKey: authKey,
        id: lib.id,
        type: lib.type,
        name: lib.name,
        poster: lib.poster,
        videoId: lib.videoId,
        offsetMs: Int(position * 1000),
        durationMs: Int(duration * 1000)
    }
    t.observeField("result", "onSaved")
    m.saveTasks.push(t)
    if m.saveTasks.count() > 6 then m.saveTasks.shift()
    t.control = "RUN"
    print "[library] gravando ("; reason; ") "; lib.name; " em "; Int(position); "s de "; Int(duration); "s"
end sub

sub onSaved(event as object)
    r = event.getData()
    if r.error <> invalid
        logError(r.error)
        print "[library] erro: "; r.error
    else
        print "[library] gravado: "; r.response
    end if
end sub

sub onStop()
    stopPrefetch()
    saveProgress("exit")
    m.saveTimer.control = "stop"
    closeMenu()
    m.video.control = "stop"
    m.video.visible = false
    m.shade.visible = false
    m.poll.control = "stop"
    for each t in m.tasks
        t.control = "STOP"
    end for
    m.tasks = []
    m.phase = "prepare"
end sub
