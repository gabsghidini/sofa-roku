sub init()
    m.poster = m.top.findNode("poster")
    m.name = m.top.findNode("name")
    m.top.scaleRotateCenter = [60, 105]
end sub

sub onContent()
    c = m.top.itemContent
    if c = invalid then return
    m.poster.uri = c.HDPosterUrl
    m.name.text = c.title
end sub

' Estilo Apple TV: o item em foco cresce um pouco e o titulo fica branco; sem moldura colorida.
sub onFocus()
    if m.top.itemHasFocus
        m.top.scale = [1.1, 1.1]
        m.name.color = "0xFFFFFFFF"
    else
        m.top.scale = [1, 1]
        m.name.color = "0xAAAAAAFF"
    end if
end sub
