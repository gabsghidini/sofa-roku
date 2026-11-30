sub init()
    m.title = m.top.findNode("title")
    m.bar = m.top.findNode("bar")
    m.status = m.top.findNode("status")
    m.list = m.top.findNode("list")
    m.qualities = ["Todas", "4K", "1080p", "720p", "SD"]
    m.sorts = ["Seeds", "Tamanho", "Qualidade"]
    m.seedSteps = [0, 5, 20, 50, 100]
    m.qi = 0
    m.si = 0
    m.mi = 0
    m.items = []
    m.shown = []
    m.tasks = []
    m.total = 0
    m.done = 0
    m.list.observeField("itemSelected", "onSelect")
    m.top.observeField("focusedChild", "onFocusChange")
end sub

sub onFocusChange()
    if m.top.hasFocus() then m.list.setFocus(true)
end sub

sub onTarget()
    target = m.top.target
    m.title.text = target.title
    m.items = []
    m.shown = []
    m.tasks = []
    m.total = 0
    m.done = 0
    m.list.content = CreateObject("roSGNode", "ContentNode")
    parts = target.id.Split("/")
    m.kind = parts[0]
    m.id = parts[1]
    updateBar()

    authKey = regRead("authKey")
    if authKey = ""
        m.status.text = "Faca login (tecla * na home) para carregar seus addons."
        return
    end if
    m.status.text = "Carregando seus addons..."
    t = CreateObject("roSGNode", "HttpTask")
    t.url = "https://api.strem.io/api/addonCollectionGet"
    t.body = FormatJson({ type: "AddonCollectionGet", authKey: authKey, update: true })
    t.observeField("result", "onAddons")
    m.tasks.push(t)
    t.control = "RUN"
end sub

sub onAddons(event as object)
    data = event.getData()
    if data.result = invalid or data.result.addons = invalid
        m.status.text = "Nao consegui ler seus addons. Faca login de novo."
        return
    end if
    for each addon in data.result.addons
        if addon.manifest <> invalid and addon.transportUrl <> invalid
            if addonSupports(addon.manifest, "stream", m.kind, m.id) then fetchStreams(addon)
        end if
    end for
    if m.total = 0 then m.status.text = "Nenhum addon de streams instalado na sua conta."
end sub

sub fetchStreams(addon as object)
    t = CreateObject("roSGNode", "HttpTask")
    t.id = addon.manifest.name
    t.url = addonBase(addon) + "stream/" + m.kind + "/" + m.id + ".json"
    t.observeField("result", "onStreams")
    m.tasks.push(t)
    m.total = m.total + 1
    t.control = "RUN"
    m.status.text = "Buscando em " + m.total.toStr() + " addon(s)..."
end sub

sub onStreams(event as object)
    addonName = event.getRoSGNode().id
    data = event.getData()
    m.done = m.done + 1
    if data.streams <> invalid
        for each s in data.streams
            m.items.push(parseStream(s, addonName))
        end for
    end if
    refresh()
end sub


function parseStream(s as object, addonName as string) as object
    text = ""
    nameTxt = ""
    if s.name <> invalid then nameTxt = s.name
    if s.title <> invalid then text = s.title
    if s.description <> invalid then text = text + chr(10) + s.description
    full = LCase(nameTxt + " " + text)

    seeds = -1
    if s.seeders <> invalid
        seeds = Int(s.seeders)
    else
        rx = CreateObject("roRegex", chr(128100) + "\s*(\d+)", "")
        r = rx.Match(text)
        if r.count() > 1 then seeds = r[1].toInt()
    end if

    sizeBytes = 0#
    sizeText = ""
    rx2 = CreateObject("roRegex", chr(128190) + "\s*([\d\.,]+)\s*([KMGTkmgt])i?[Bb]", "")
    r2 = rx2.Match(text)
    if r2.count() > 2
        num = Val(r2[1].Replace(",", "."))
        unit = UCase(r2[2])
        mult = 1024#
        if unit = "M"
            mult = 1024# * 1024#
        else if unit = "G"
            mult = 1024# * 1024# * 1024#
        else if unit = "T"
            mult = 1024# * 1024# * 1024# * 1024#
        end if
        sizeBytes = num * mult
        sizeText = r2[1] + " " + unit + "B"
    end if

    quality = "SD"
    qrank = 1
    if full.Instr("2160p") >= 0 or full.Instr("4k") >= 0
        quality = "4K"
        qrank = 4
    else if full.Instr("1080p") >= 0
        quality = "1080p"
        qrank = 3
    else if full.Instr("720p") >= 0
        quality = "720p"
        qrank = 2
    end if

    line1 = nameTxt
    lines = text.Split(chr(10))
    for each l in lines
        if l <> ""
            line1 = l
            exit for
        end if
    end for

    meta = ""
    if seeds >= 0
        meta = seeds.toStr() + " seeds"
    else if s.url <> invalid
        meta = "direto"
    else
        meta = "? seeds"
    end if
    if sizeText <> "" then meta = meta + "  |  " + sizeText
    meta = meta + "  |  " + addonName

    return {
        title: "[" + quality + "] " + line1,
        meta: meta,
        quality: quality,
        qrank: qrank,
        seeds: seeds,
        size: sizeBytes,
        stream: s
    }
end function

sub refresh()
    minSeeds = m.seedSteps[m.mi]
    wantQ = m.qualities[m.qi]
    list = []
    for each it in m.items
        okQ = (m.qi = 0) or (it.quality = wantQ)
        okS = (it.seeds < 0) or (it.seeds >= minSeeds)
        if okQ and okS then list.push(it)
    end for

    sortKey = "seeds"
    if m.si = 1 then sortKey = "size"
    if m.si = 2 then sortKey = "qrank"
    list.SortBy(sortKey, "r")
    m.shown = list

    prev = m.list.itemFocused
    c = CreateObject("roSGNode", "ContentNode")
    for each it in list
        n = c.createChild("ContentNode")
        n.title = it.title
        n.description = it.meta
    end for
    m.list.content = c
    if prev > 0 and prev < list.count() then m.list.jumpToItem = prev

    msg = list.count().toStr() + " streams"
    if list.count() <> m.items.count() then msg = msg + " (de " + m.items.count().toStr() + ")"
    msg = msg + "  |  addons " + m.done.toStr() + "/" + m.total.toStr()
    if m.done < m.total then msg = msg + " buscando..."
    m.status.text = msg
    updateBar()
end sub

sub updateBar()
    m.bar.text = "Esq: Qualidade [" + m.qualities[m.qi] + "]     Dir: Ordem [" + m.sorts[m.si] + "]     *: Min seeds [" + m.seedSteps[m.mi].toStr() + "]"
end sub

sub onSelect()
    i = m.list.itemSelected
    if i < 0 or i >= m.shown.count() then return
    it = m.shown[i]
    m.top.picked = { title: m.top.target.title, label: it.title, meta: it.meta, stream: it.stream, kind: m.kind, id: m.id, runtime: m.top.target.runtime, lib: m.top.target.lib, resumeMs: m.top.target.resumeMs }
end sub

function onKeyEvent(key as string, press as boolean) as boolean
    if not press then return false
    if key = "left"
        m.qi = (m.qi + 1) mod m.qualities.count()
    else if key = "right"
        m.si = (m.si + 1) mod m.sorts.count()
    else if key = "options"
        m.mi = (m.mi + 1) mod m.seedSteps.count()
    else
        return false
    end if
    refresh()
    return true
end function
