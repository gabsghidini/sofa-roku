sub init()
    m.rows = m.top.findNode("rows")
    m.loading = m.top.findNode("loading")
    m.searchBtn = m.top.findNode("searchBtn")
    m.hint = m.top.findNode("hint")
    m.tasks = []
    m.reqId = 0
    m.popular = invalid
    m.searching = false
    m.query = ""
    m.kinds = []

    sc = CreateObject("roSGNode", "ContentNode")
    n = sc.createChild("ContentNode")
    n.title = "Buscar filme ou serie..."
    m.searchBtn.content = sc

    m.rows.observeField("rowItemSelected", "onItemSelected")
    m.searchBtn.observeField("itemSelected", "onSearchPressed")
    m.top.observeField("focusedChild", "onFocusChange")

    loadCatalogs("", "popular")
end sub

sub onUser()
    m.top.findNode("user").text = m.top.userLabel
end sub

sub onFocusChange()
    if m.top.hasFocus() and m.rows.visible then m.rows.setFocus(true)
end sub

' Depois de assistir algo, recarrega pra "Continuar assistindo" mostrar o novo progresso.
sub onRefresh()
    if not m.searching then loadCatalogs("", "popular")
end sub

' ---- catalogos (continuar assistindo, populares ou busca) ----
sub loadCatalogs(query as string, mode as string)
    m.results = {}
    m.mode = mode
    m.kinds = [
        { kind: "movie", title: "Filmes" },
        { kind: "series", title: "Series" }
    ]
    authKey = regRead("authKey")
    if mode = "popular" and authKey <> ""
        m.kinds.unshift({ kind: "library", title: "Continuar assistindo" })
    end if

    ' numero do pedido: respostas de pedidos antigos sao descartadas
    m.reqId = m.reqId + 1
    for each k in m.kinds
        t = CreateObject("roSGNode", "HttpTask")
        t.id = m.reqId.toStr() + ":" + k.kind
        if k.kind = "library"
            t.url = "https://api.strem.io/api/datastoreGet"
            t.body = FormatJson({ authKey: authKey, collection: "libraryItem", ids: [], all: true })
        else if mode = "search"
            ' roUrlTransfer nao existe na thread de UI; a propria string sabe se codificar
            t.url = "https://v3-cinemeta.strem.io/catalog/" + k.kind + "/top/search=" + query.EncodeUriComponent() + ".json"
        else
            t.url = "https://v3-cinemeta.strem.io/catalog/" + k.kind + "/top.json"
        end if
        t.observeField("result", "onCatalog")
        m.tasks.push(t)
        t.control = "RUN"
    end for
end sub

sub onCatalog(event as object)
    parts = event.getRoSGNode().id.Split(":")
    if parts[0] <> m.reqId.toStr() then return
    kind = parts[1]
    m.results[kind] = event.getData()
    if m.results.count() < m.kinds.count() then return
    buildRows()
end sub

' Itens da biblioteca com progresso (timeOffset > 0), do mais recente pro mais antigo.
function libraryItems(data as object) as object
    found = []
    if data.result = invalid or type(data.result) <> "roArray" then return found
    for each it in data.result
        if it.state <> invalid and it.removed <> true and it.temp <> true
            isShow = (it.type = "movie" or it.type = "series")
            watched = it.state.timeOffset
            if isShow and watched <> invalid and watched > 0
                stamp = ""
                if it.state.lastWatched <> invalid then stamp = it.state.lastWatched
                found.push({ t: stamp, id: it.type + "/" + it["_id"], name: it.name, poster: it.poster })
            end if
        end if
    end for
    found.SortBy("t", "r")
    return found
end function

sub buildRows()
    root = CreateObject("roSGNode", "ContentNode")
    errMsg = ""
    for each k in m.kinds
        data = m.results[k.kind]
        if k.kind = "library"
            items = libraryItems(data)
            if items.count() > 0
                row = root.createChild("ContentNode")
                row.title = k.title
                count = 0
                for each li in items
                    item = row.createChild("ContentNode")
                    item.id = li.id
                    item.title = li.name
                    if li.poster <> invalid then item.HDPosterUrl = li.poster
                    count = count + 1
                    if count >= 20 then exit for
                end for
            end if
        else if data.metas = invalid
            if data.error <> invalid then errMsg = data.error
        else if data.metas.count() > 0
            row = root.createChild("ContentNode")
            if m.mode = "search"
                row.title = k.title + " para """ + m.query + """"
            else
                row.title = k.title + " populares"
            end if
            count = 0
            for each meta in data.metas
                item = row.createChild("ContentNode")
                item.id = k.kind + "/" + meta.id
                item.title = meta.name
                if meta.poster <> invalid then item.HDPosterUrl = meta.poster
                count = count + 1
                if count >= 30 then exit for
            end for
        end if
    end for

    if root.getChildCount() = 0
        m.rows.visible = false
        m.loading.visible = true
        if m.mode = "search"
            m.loading.text = "Nada encontrado para """ + m.query + """. Aperte Voltar para limpar a busca."
        else
            m.loading.text = "Erro ao carregar catalogos: " + errMsg
            logError("catalogo: " + errMsg)
        end if
        if m.top.isInFocusChain() then m.searchBtn.setFocus(true)
        return
    end if

    if m.mode = "popular" then m.popular = root
    showContent(root)
end sub

sub showContent(root as object)
    m.rows.numRows = root.getChildCount()
    m.rows.content = root
    m.rows.jumpToRowItem = [0, 0]
    m.loading.visible = false
    m.rows.visible = true
    if m.top.isInFocusChain() then m.rows.setFocus(true)
end sub

sub onItemSelected()
    idx = m.rows.rowItemSelected
    row = m.rows.content.getChild(idx[0])
    item = row.getChild(idx[1])
    m.top.selected = item.id
end sub

' ---- busca ----
sub onSearchPressed()
    d = CreateObject("roSGNode", "StandardKeyboardDialog")
    d.title = "Buscar filme ou serie"
    d.text = m.query
    d.buttons = ["Buscar", "Cancelar"]
    d.observeFieldScoped("buttonSelected", "onSearchDialog")
    m.dlg = d
    m.top.getScene().dialog = d
end sub

sub onSearchDialog()
    pressed = m.dlg.buttonSelected
    q = m.dlg.text.Trim()
    m.dlg.close = true
    if pressed <> 0 or q = "" then return
    runSearch(q)
end sub

sub runSearch(q as string)
    m.query = q
    m.searching = true
    m.rows.visible = false
    m.loading.visible = true
    m.loading.text = "Buscando """ + q + """..."
    m.hint.text = "OK: abrir     Cima: nova busca     Voltar: limpar busca"
    loadCatalogs(q, "search")
end sub

sub clearSearch()
    m.searching = false
    m.query = ""
    m.hint.text = "OK: abrir     Cima: buscar     *: configuracoes     Voltar: sair"
    if m.popular <> invalid
        m.mode = "popular"
        showContent(m.popular)
    else
        loadCatalogs("", "popular")
    end if
end sub

function onKeyEvent(key as string, press as boolean) as boolean
    if not press then return false
    if key = "up" and m.rows.hasFocus()
        m.searchBtn.setFocus(true)
        return true
    end if
    if key = "down" and m.searchBtn.hasFocus() and m.rows.visible
        m.rows.setFocus(true)
        return true
    end if
    if key = "back" and m.searching
        clearSearch()
        return true
    end if
    return false
end function
