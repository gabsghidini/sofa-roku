' Mantem o stremio-service baixando enquanto o video esta pausado.
'
' O servidor so baixa o que algum leitor esta pedindo. Com o video pausado o Roku enche o buffer
' dele e para de pedir, a lista de pedidos do servidor esvazia e o download para. Esta tarefa le o
' arquivo a frente da posicao atual, em pedacos de 2 MB, e descarta os dados: o servidor guarda
' tudo no cache e o filme retoma sem travar. Para quando o PlayerScreen manda parar a tarefa.
sub init()
    m.top.functionName = "run"
end sub

sub run()
    i = m.top.input
    chunk& = 2097152&
    ' posicao em LongInteger: arquivos passam de 2 GB e Integer estouraria
    pos& = i.startMB * 1048576&
    limit& = i.sizeMB * 1048576&

    while pos& < limit&
        http = CreateObject("roUrlTransfer")
        port = CreateObject("roMessagePort")
        http.SetMessagePort(port)
        http.SetUrl(i.url)
        http.AddHeader("Range", "bytes=" + pos&.toStr() + "-" + (pos& + chunk& - 1&).toStr())
        if http.AsyncGetToString()
            msg = wait(40000, port)
            if type(msg) = "roUrlEvent"
                code = msg.GetResponseCode()
                if code = 200 or code = 206
                    pos& = pos& + chunk&
                else
                    sleep(3000)
                end if
            else
                http.AsyncCancel()
                sleep(2000)
            end if
        else
            sleep(2000)
        end if
    end while
end sub
