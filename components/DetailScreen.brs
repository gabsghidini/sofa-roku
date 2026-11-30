' Niveis: "movie" (um botao), "seasons" (lista de temporadas), "episodes" (episodios da temporada).
sub init()
    m.poster = m.top.findNode("poster")
    m.title = m.top.findNode("title")
    m.info = m.top.findNode("info")
    m.desc = m.top.findNode("desc")
    m.actions = m.top.findNode("actions")
    m.listTitle = m.top.findNode("listTitle")
    m.hint = m.top.findNode("hint")
    m.tasks = []
    m.entries = []
    m.seasons = []
    m.level = "movie"
    m.curSeason = 0
    m.still = m.top.findNode("still")
    m.bg = m.top.findNode("bg")
    m.bgUrl = ""
    m.seriesInfo = ""
    m.seriesDesc = ""
    m.actions.observeField("itemSelected", "onSelect")
    m.actions.observeField("itemFocused", "onFocused")
    m.top.observeField("focusedChild", "onFocusChange")
end sub

' Nos episodios: imagem, data e sinopse do episodio em foco. Nas temporadas: dados da serie.
sub onFocused()
    if m.level <> "episodes" then return
    updatePanel(m.actions.itemFocused)
end sub

sub updatePanel(i as integer)
    if i < 0 or i >= m.entries.count() then return
    e = m.entries[i]
    if e.thumb <> invalid and e.thumb <> ""
        m.still.uri = e.thumb
    else
        m.still.uri = ""
    end if
    tag = "T" + e.season.toStr() + " E" + e.number.toStr()
    if e.season = 0 then tag = "Especial E" + e.number.toStr()
    if e.released <> "" then tag = tag + "  |  " + e.released
    m.info.text = tag
    if e.overview <> ""
        m.desc.text = e.overview
    else
        m.desc.text = "(sem sinopse para este episodio)"
    end if
end sub

sub showSeriesInfo()
    m.still.visible = false
    m.info.text = m.seriesInfo
    m.desc.text = m.seriesDesc
end sub

sub onFocusChange()
    if m.top.hasFocus() then m.actions.setFocus(true)
end sub

sub onItem()
    m.poster.uri = ""
    m.title.text = "Carregando..."
    m.info.text = ""
    m.desc.text = ""
    m.listTitle.text = ""
    m.entries = []
    m.seasons = []
    m.level = "movie"
    m.still.visible = false
    m.bg.uri = ""
    m.actions.content = CreateObject("roSGNode", "ContentNode")
    ' item pode vir de "Continuar assistindo": "tipo/imdb|episodio|milissegundos"
    pieces = m.top.item.Split("|")
    m.resumeVideo = ""
    m.resumeMs = 0
    if pieces.count() >= 2 then m.resumeVideo = pieces[1]
    if pieces.count() >= 3 then m.resumeMs = pieces[2].toInt()
    parts = pieces[0].Split("/")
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
        logError("detalhes de " + m.imdb + ": sem resposta")
        return
    end if
    meta = data.meta
    m.name = meta.name
    m.posterUrl = ""
    if meta.poster <> invalid then m.posterUrl = meta.poster
    m.bgUrl = ""
    if meta.background <> invalid then m.bgUrl = meta.background
    m.bg.uri = m.bgUrl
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
    m.seriesInfo = info
    m.seriesDesc = ""
    m.seriesDesc = cleanText(meta.description)
    m.desc.text = m.seriesDesc

    if m.kind = "series" and meta.videos <> invalid
        buildSeasons(meta)
        resumeAt = findResume()
        if resumeAt <> invalid
            ' veio de "Continuar assistindo": abre direto no episodio em que parou
            m.curSeason = resumeAt.season
            showEpisodes(resumeAt.season)
            m.actions.jumpToItem = resumeAt.episode
            updatePanel(resumeAt.episode)
        else if m.seasons.count() = 1
            showEpisodes(0)
        else
            showSeasons()
        end if
    else
        m.level = "movie"
        m.actions.itemSize = [820, 44]
        m.still.visible = false
        m.entries = [{ label: "Ver streams", id: m.imdb, title: meta.name }]
        m.listTitle.text = ""
        m.hint.text = "OK: ver streams     Voltar: catalogo"
        fillList(["Ver streams"])
    end if
end sub

' Agrupa os episodios por temporada (1, 2, 3... e Especiais por ultimo).
sub buildSeasons(meta as object)
    groups = {}
    nums = []
    for each v in meta.videos
        if v.season <> invalid and v.episode <> invalid
            key = v.season.toStr()
            if not groups.DoesExist(key)
                groups[key] = []
                nums.push(v.season)
            end if
            epName = ""
            if v.name <> invalid then epName = v.name
            if v.title <> invalid then epName = v.title
            label = "E" + v.episode.toStr()
            if epName <> "" then label = label + "   " + epName
            seasonTag = "T" + v.season.toStr()
            overview = ""
            if v.overview <> invalid then overview = cleanText(v.overview)
            if overview = "" and v.description <> invalid then overview = cleanText(v.description)
            released = ""
            if v.released <> invalid then released = Left(v.released, 10)
            thumb = ""
            if v.thumbnail <> invalid then thumb = v.thumbnail
            groups[key].push({
                label: label, id: v.id, title: meta.name + " " + seasonTag + " E" + v.episode.toStr(),
                overview: overview, released: released, thumb: thumb, season: v.season, number: v.episode
            })
        end if
    end for
    nums.Sort()
    ordered = []
    for each n in nums
        if n > 0 then ordered.push(n)
    end for
    for each n in nums
        if n = 0 then ordered.push(n)
    end for

    m.seasons = []
    for each n in ordered
        eps = groups[n.toStr()]
        name = "Temporada " + n.toStr()
        if n = 0 then name = "Especiais"
        m.seasons.push({ name: name, eps: eps })
    end for
end sub

' Acha o episodio salvo na biblioteca e marca o titulo dele. Devolve { season, episode } ou invalid.
function findResume() as dynamic
    if m.resumeVideo = "" then return invalid
    for si = 0 to m.seasons.count() - 1
        eps = m.seasons[si].eps
        for ei = 0 to eps.count() - 1
            if eps[ei].id = m.resumeVideo
                eps[ei].label = eps[ei].label + "   (continuar)"
                return { season: si, episode: ei }
            end if
        end for
    end for
    return invalid
end function

sub showSeasons()
    m.level = "seasons"
    m.entries = []
    labels = []
    for each s in m.seasons
        labels.push(s.name + "   (" + s.eps.count().toStr() + " episodios)")
        m.entries.push({ season: true })
    end for
    m.listTitle.text = "Temporadas"
    m.hint.text = "OK: abrir     Voltar: catalogo"
    m.actions.itemSize = [820, 44]
    showSeriesInfo()
    fillList(labels)
    m.actions.jumpToItem = m.curSeason
end sub

sub showEpisodes(idx as integer)
    m.level = "episodes"
    m.curSeason = idx
    season = m.seasons[idx]
    m.entries = season.eps
    labels = []
    for each e in season.eps
        labels.push(e.label)
    end for
    m.listTitle.text = season.name
    if m.seasons.count() > 1
        m.hint.text = "OK: ver streams     Voltar: temporadas"
    else
        m.hint.text = "OK: ver streams     Voltar: catalogo"
    end if
    m.actions.itemSize = [440, 44]
    m.still.visible = true
    fillList(labels)
    updatePanel(0)
end sub

sub fillList(labels as object)
    c = CreateObject("roSGNode", "ContentNode")
    for each l in labels
        n = c.createChild("ContentNode")
        n.title = l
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
    if m.level = "seasons"
        showEpisodes(i)
        return
    end if
    e = m.entries[i]
    ' lib: dados pra gravar o progresso na biblioteca (id do titulo, nome, poster e episodio)
    lib = { id: m.imdb, type: m.kind, name: m.name, poster: m.posterUrl, bg: m.bgUrl, videoId: e.id }
    ' retoma de onde parou so no episodio (ou filme) que veio de "Continuar assistindo"
    resumeMs = 0
    if m.resumeVideo <> "" and e.id = m.resumeVideo then resumeMs = m.resumeMs
    m.top.play = { id: m.kind + "/" + e.id, title: e.title, runtime: m.runtime, lib: lib, resumeMs: resumeMs }
end sub

' Voltar nos episodios leva as temporadas; fora disso o MainScene cuida.
function onKeyEvent(key as string, press as boolean) as boolean
    if press and key = "back" and m.level = "episodes" and m.seasons.count() > 1
        showSeasons()
        return true
    end if
    return false
end function
