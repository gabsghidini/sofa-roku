sub init()
    m.poster = m.top.findNode("poster")
    m.title = m.top.findNode("title")
    m.info = m.top.findNode("info")
    m.desc = m.top.findNode("desc")
    m.actions = m.top.findNode("actions")
    m.tasks = []
    m.entries = []
    m.actions.observeField("itemSelected", "onSelect")
    m.top.observeField("focusedChild", "onFocusChange")
end sub

sub onFocusChange()
    if m.top.hasFocus() then m.actions.setFocus(true)
end sub

sub onItem()
    m.poster.uri = ""
    m.title.text = "Carregando..."
    m.info.text = ""
    m.desc.text = ""
    m.entries = []
    m.actions.content = CreateObject("roSGNode", "ContentNode")
    parts = m.top.item.Split("/")
    if parts.count() < 2 then return
    m.kind = parts[0]
    m.imdb = parts[1]
    t = CreateObject("roSGNode", "HttpTask")
    t.url = "https://v3-cinemeta.strem.io/meta/" + m.kind + "/" + m.imdb + ".json"
    t.observeField("result", "onMeta")
    m.tasks = [t]
    t.control = "RUN"
end sub

sub onMeta(event as object)
    data = event.getData()
    if data.meta = invalid
        m.title.text = "Erro ao carregar detalhes"
        return
    end if
    meta = data.meta
    m.name = meta.name
    m.runtime = parseRuntime(meta.runtime)
    m.title.text = meta.name
    if meta.poster <> invalid then m.poster.uri = meta.poster

    bits = []
    if meta.releaseInfo <> invalid then bits.push(meta.releaseInfo)
    if meta.runtime <> invalid then bits.push(meta.runtime)
    if meta.imdbRating <> invalid then bits.push("IMDb " + meta.imdbRating)
    if meta.genres <> invalid
        g = ""
        for each x in meta.genres
            if g <> "" then g = g + ", "
            g = g + x
        end for
        bits.push(g)
    end if
    info = ""
    for each b in bits
        if info <> "" then info = info + "  |  "
        info = info + b
    end for
    m.info.text = info
    if meta.description <> invalid then m.desc.text = meta.description

    c = CreateObject("roSGNode", "ContentNode")
    m.entries = []
    if m.kind = "series" and meta.videos <> invalid
        specials = []
        for each v in meta.videos
            if v.season <> invalid and v.episode <> invalid
                label = "T" + v.season.toStr() + " E" + v.episode.toStr()
                epName = ""
                if v.name <> invalid then epName = v.name
                if v.title <> invalid then epName = v.title
                if epName <> "" then label = label + "   " + epName
                entry = { label: label, id: v.id, title: meta.name + " " + label }
                if v.season = 0
                    specials.push(entry)
                else
                    m.entries.push(entry)
                end if
            end if
        end for
        for each e in specials
            m.entries.push(e)
        end for
    else
        m.entries.push({ label: "Ver streams", id: m.imdb, title: meta.name })
    end if
    for each e in m.entries
        n = c.createChild("ContentNode")
        n.title = e.label
    end for
    m.actions.content = c
    if m.top.isInFocusChain() then m.actions.setFocus(true)
end sub

' "136 min" ou "2h 16min" viram minutos; devolve invalid se nao entender
function parseRuntime(text as dynamic) as dynamic
    if text = invalid then return invalid
    s = LCase(text)
    total = 0
    h = CreateObject("roRegex", "(\d+)\s*h", "").Match(s)
    if h.count() > 1 then total = total + h[1].toInt() * 60
    mi = CreateObject("roRegex", "(\d+)\s*m", "").Match(s)
    if mi.count() > 1 then total = total + mi[1].toInt()
    if total = 0 then return invalid
    return total
end function

sub onSelect()
    i = m.actions.itemSelected
    if i < 0 or i >= m.entries.count() then return
    e = m.entries[i]
    m.top.play = { id: m.kind + "/" + e.id, title: e.title, runtime: m.runtime }
end sub
