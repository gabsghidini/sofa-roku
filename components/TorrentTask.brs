' Cria o torrent no stremio-service, escolhe o arquivo e espera o buffer inicial.
sub init()
    m.top.functionName = "run"
end sub

sub run()
    inp = m.top.input
    base = inp.base
    hash = inp.infoHash

    sources = ["dht:" + hash]
    if inp.sources <> invalid
        for each s in inp.sources
            if sources.count() >= 30 then exit for
            sources.push(s)
        end for
    end if

    ' trackers publicos extras: addons as vezes mandam so DHT
    extra = [
        "udp://tracker.opentrackr.org:1337/announce",
        "udp://open.stealth.si:80/announce",
        "udp://tracker.torrent.eu.org:451/announce",
        "udp://exodus.desync.com:6969/announce",
        "udp://open.demonii.com:1337/announce",
        "udp://tracker.tiny-vps.com:6969/announce"
    ]
    for each tr in extra
        sources.push("tracker:" + tr)
    end for

    ' JSON montado a mao: FormatJson do BrightScript minusculiza as chaves
    ' (infoHash vira infohash) e o servidor Stremio exige camelCase.
    q = chr(34)
    body = "{" + q + "torrent" + q + ":{" + q + "infoHash" + q + ":" + q + hash + q + "},"
    body = body + q + "peerSearch" + q + ":{" + q + "sources" + q + ":" + FormatJson(sources) + ","
    body = body + q + "min" + q + ":40," + q + "max" + q + ":150}"
    if inp.season <> invalid
        body = body + "," + q + "guessFileIdx" + q + ":{" + q + "season" + q + ":" + inp.season.toStr() + ","
        body = body + q + "episode" + q + ":" + inp.episode.toStr() + "}"
    end if
    body = body + "}"

    m.top.status = "Conectando ao servidor..."
    info = httpJson(base + "/" + hash + "/create", body, 60000)
    if info.error <> invalid
        m.top.result = { error: "Nao consegui abrir esse torrent (sem peers ou sem seeds). Escolha outro stream da lista. [" + info.error + "]" }
        return
    end if

    idx = -1
    if inp.fileIdx <> invalid
        idx = inp.fileIdx
    else if info.guessedFileIdx <> invalid
        idx = info.guessedFileIdx
    else if info.files <> invalid
        biggest = 0#
        i = 0
        for each f in info.files
            if f.length <> invalid and f.length > biggest
                biggest = f.length
                idx = i
            end if
            i = i + 1
        end for
    end if
    if idx < 0
        m.top.result = { error: "Nenhum arquivo de video no torrent." }
        return
    end if

    fileName = ""
    fileSize = 0#
    if info.files <> invalid and idx < info.files.count()
        fileName = info.files[idx].name
        ' length por regex: ParseJson estoura arquivos acima de 2 GB
        if info._raw <> invalid
            all = CreateObject("roRegex", chr(34) + "length" + chr(34) + ":(\d+)", "").MatchAll(info._raw)
            if idx < all.count() then fileSize = CDbl(Val(all[idx][1]))
        end if
    end if

    timer = CreateObject("roTimespan")
    m.top.status = "Buscando peers..."
    streamUrl = base + "/" + hash + "/" + idx.toStr()
    while timer.TotalMilliseconds() < 120000
        st = httpJson(streamUrl + "/stats.json", "", 10000)
        if st.error = invalid
            peers = 0
            dl = 0#
            if st.peers <> invalid then peers = st.peers
            if st.downloaded <> invalid then dl = st.downloaded
            mb = Int(dl / 1048576)
            m.top.status = peers.toStr() + " peers  |  " + mb.toStr() + " MB baixados  |  aguardando dados..."
        end if
        ' o pedido de bytes inicia o download e confirma que os peers entregam
        code = httpProbe(streamUrl, 20000)
        print "[torrent] probe HTTP "; code
        if code = 200 or code = 206
            m.top.result = { url: streamUrl, name: fileName, hash: hash, idx: idx, size: fileSize }
            return
        end if
        sleep(1000)
    end while
    m.top.result = { error: "Sem peers suficientes (tempo esgotado). Tente outro stream com mais seeds." }
end sub
