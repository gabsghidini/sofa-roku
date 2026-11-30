sub init()
    m.soft = m.top.findNode("soft")
    m.hot = m.top.findNode("hot")
    m.text = m.top.findNode("text")
end sub

sub onSize()
    w = m.top.width
    h = m.top.height
    m.soft.width = w
    m.soft.height = h
    m.hot.width = w
    m.hot.height = h
    m.text.width = w - 44
    m.text.height = h
end sub

sub onContent()
    c = m.top.itemContent
    if c = invalid then return
    m.text.text = c.title
end sub

sub onFocus()
    if m.top.itemHasFocus
        m.hot.visible = true
        m.soft.visible = false
        m.text.color = "0x1A1830FF"
    else
        m.hot.visible = false
        m.soft.visible = true
        m.text.color = "0xEEEEEEFF"
    end if
end sub
