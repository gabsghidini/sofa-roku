' args.contentId funciona como deep link: "movie/tt0111161", "series/tt0944947" ou "settings".
' Com o app ja aberto, o Roku entrega o link como evento roInput.
sub Main(args as dynamic)
    screen = CreateObject("roSGScreen")
    port = CreateObject("roMessagePort")
    screen.setMessagePort(port)
    input = CreateObject("roInput")
    input.setMessagePort(port)
    scene = screen.CreateScene("MainScene")
    screen.show()
    if args <> invalid and args.contentId <> invalid then scene.deeplink = args.contentId
    while true
        msg = wait(0, port)
        if type(msg) = "roSGScreenEvent" and msg.isScreenClosed()
            return
        else if type(msg) = "roInputEvent" and msg.isInput()
            info = msg.getInfo()
            if info.contentId <> invalid then scene.deeplink = info.contentId
        end if
    end while
end sub
