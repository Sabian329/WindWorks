import AppKit
import simd

let ink=0x0b2637, mint=0x61f5c2, white=0xffffff, mist=0xc6dce4
func paint(_ x:Double,_ y:Double,_ w:Double,_ h:Double,_ c:Int,_ radius:Double=0,_ alpha:Double=1) {
    color(c,alpha).setFill()
    NSBezierPath(roundedRect:NSRect(x:x,y:y,width:w,height:h),xRadius:radius,yRadius:radius).fill()
}
func label(_ str:String,_ x:Double,_ y:Double,_ size:Double,_ c:Int=white,_ weight:NSFont.Weight = .medium,_ align:Double=0,_ mono:Bool=false) {
    let font=mono ? NSFont.monospacedSystemFont(ofSize:size,weight:weight):NSFont.systemFont(ofSize:size,weight:weight)
    let attr:[NSAttributedString.Key:Any]=[.font:font,.foregroundColor:color(c)]
    let t=str as NSString
    t.draw(at:NSPoint(x:x-align*t.size(withAttributes:attr).width,y:y),withAttributes:attr)
}
func segment(_ a:P,_ b:P,_ c:Int,_ w:Double=2) {
    let path=NSBezierPath();path.move(to:.init(x:a.x,y:a.y));path.line(to:.init(x:b.x,y:b.y))
    path.lineWidth=w;path.lineCapStyle = .round;color(c).setStroke();path.stroke()
}
func dotAt(_ p:P,_ r:Double,_ c:Int,_ alpha:Double=1) {
    color(c,alpha).setFill();NSBezierPath(ovalIn:NSRect(x:p.x-r,y:p.y-r,width:2*r,height:2*r)).fill()
}
func logo(_ p:P,_ r:Double,_ c:Int) {
    for k in 0...2 {
        let v=dir(0.39+Double(k)*pi*2/3)
        segment(p,p+v*r,c,r*0.21)
        segment(p+v*r*0.29,p+v*r*0.64+P(-v.y,v.x)*r*0.095,c,r*0.22)
    }
    dotAt(p,r*0.18,c)
}
final class HUD:NSView {
    let game:Game, world:World
    var reportPhoto:NSImage?,reportCode:String?
    init(_ g:Game,_ w:World){game=g;world=w;super.init(frame:.zero)}
    required init?(coder:NSCoder){fatalError()}
    override var isFlipped:Bool {true}
    override func hitTest(_ point:NSPoint)->NSView? {nil}
    var w:Double {bounds.width}
    var h:Double {bounds.height}
    var x:Double {w/2}
    var y:Double {h/2}
    func primary(_ text:String,_ a:Double,_ b:Double,_ width:Double) {
        paint(a,b,width,49,mint,12);label(text,a+width/2,b+14,16,ink,.bold,0.5)
    }
    func intro() {
        let a=w*0.072
        NSGradient(colors:[color(0x072437,0.98),color(0x072437,0.80),color(0x072437,0)])!.draw(in:NSRect(x:0,y:0,width:w*0.72,height:h),angle:0)
        logo(P(a+16,53),17,mint)
        label("WW    /    SERWIS  TURBIN",a+51,45,13,mint,.bold,0,true)
        let size=min(w*0.077,105)
        label("WindWorks",a-4,y-size*1.35,size,white,.heavy)
        label("Złap wiatr na wysokości 108 metrów.",a,y-9,19,white,.semibold)
        label("Skompletuj sprzęt, dojedź na farmę",a,y+28,16,mist)
        label("i napraw łopatę po burzy.",a,y+50,16,mist)
        primary(game.saved ? "Kontynuuj     ↵":"Rozpocznij zmianę     ↵",a,y+112,265)
        label("WASD   Ruch       Mysz   Widok       Esc   Pauza",a,h-37,13,white,.semibold)
        paint(graphicsLink.minX,graphicsLink.minY,graphicsLink.width,graphicsLink.height,ink,9,0.88)
        label("G    Grafika",graphicsLink.midX,graphicsLink.minY+8,15,mist,.bold,0.5)
        label("0.3   /   MAC",w-31,h-44,12,ink,.bold,1,true)
    }
    func mapView(_ big:Bool) {
        let size=big ? min(h-120,620):182
        let cx=big ? x:w-size/2-24,cy=big ? y:h-size/2-75
        let s=game.s,p=s.mode == .drive ? s.van:s.pos
        let center=big ? P(0,-153):p,scale=size/(big ? 1260:265)
        func pt(_ q:P)->P {P(cx,cy)+(q-center)*scale}
        let frame=NSRect(x:cx-size/2,y:cy-size/2,width:size,height:size)
        NSGraphicsContext.saveGraphicsState()
        NSBezierPath(roundedRect:frame,xRadius:18,yRadius:18).addClip()
        paint(frame.minX,frame.minY,size,size,0x163c43,18,0.96)
        for i in -10...10 {
            let b=Double(i)*100
            segment(pt(P(b,-1000)),pt(P(b,1000)),0x225256,1)
            segment(pt(P(-1000,b)),pt(P(1000,b)),0x225256,1)
        }
        segment(pt(P(0,-1000)),pt(P(0,1000)),0x90b9bb,5)
        for r in roads {segment(pt(P(-340,r)),pt(P(340,r)),0x90b9bb,5)}
        for (i,f) in farms.enumerated() {
            let q=pt(f.p),c=i<s.job ? mint:(i==s.job ? yellow:white)
            dotAt(q,8,ink);logo(q,9,c)
            if big {label(f.code,q.x+16,q.y-22,14,c,.bold)}
        }
        let base=pt(terminal)
        paint(base.x-7,base.y-7,14,14,mint,3)
        if big {label("Baza",base.x+19,base.y+9,15,mint,.bold)}
        if s.mode != .drive {dotAt(pt(s.van),5,yellow)}
        let me=pt(p)
        dotAt(me,8,ink);dotAt(me,5,white)
        segment(me,me+dir(s.mode == .drive ? s.heading:s.yaw)*14,white,3)
        label("N",frame.maxX-23,frame.minY+12,12,mint,.bold)
        NSGraphicsContext.restoreGraphicsState()
        if big {label("MAPA   /   M  •  Zamknij",x,frame.maxY+13,14,white,.bold,0.5,true)}
    }
    func modal() {
        let g=game,s=g.s,f=g.farm
        paint(0,0,w,h,ink,0,0.6)
        if g.panel == .map {mapView(true);return}
        let a=x-245,b=y-193
        paint(a,b,490,386,ink,23,0.98)
        logo(P(a+43,b+42),14,mint)
        label("WINDWORKS    /    \(s.cash) zł",a+73,b+34,13,mint,.bold,0,true)
        var title="",lines=[String](),button=""
        switch g.panel {
        case .contract:
            title="Zlecenie  /  "+f.code
            lines=["Uszkodzenie łopaty po burzy","Wysokość pracy     \(Int(g.damage)) m   •   łopata B","Sprzęt    liny, narzędzia, aparat i dalmierz","Wynagrodzenie     \(f.pay) zł"]
            button="Przyjmij zlecenie     ↵"
        case .report:
            title="Raport  /  "+f.code
            if reportCode != f.code,let file=g.file {
                reportCode=f.code
                let url=file.deletingLastPathComponent().appendingPathComponent("Zdjecia/"+f.code+".jpg")
                reportPhoto=NSImage(contentsOf:url)
            }
            if let shot=reportPhoto {
                let frame=NSRect(x:a+334,y:b+29,width:126,height:88)
                NSGraphicsContext.saveGraphicsState()
                NSBezierPath(roundedRect:frame,xRadius:10,yRadius:10).addClip()
                let factor=max(frame.width/shot.size.width,frame.height/shot.size.height)
                let width=shot.size.width*factor,height=shot.size.height*factor
                shot.draw(in:NSRect(x:frame.midX-width/2,y:frame.midY-height/2,width:width,height:height),
                          from:.zero,operation:.sourceOver,fraction:1,respectFlipped:true,hints:nil)
                NSGraphicsContext.restoreGraphicsState()
            }
            lines=["✓    Zdjęcie    •    pomiar  "+g.measuredText,"✓    Ubytek wypełniony i pomalowany","Jakość  \(g.grade)%    •    ślady poza ubytkiem  \(g.traceCount)","Do wypłaty     \(f.pay) zł"]
            button="Wyślij raport     ↵"
        case .paid:
            title="+ \(farms[max(0,s.job-1)].pay) zł"
            lines=["Zlecenie ukończone   •   \(s.job) z 3","Stan konta     \(s.cash) zł",g.complete ? "Wszystkie turbiny naprawione!":"Następne zlecenie czeka w bazie.","Esc   Zostań na farmie"]
            button="Rozpocznij nowy dzień w bazie     ↵"
        case .reset:
            title="Nowa gra?"
            lines=["Bieżący zapis zostanie zastąpiony.","Esc   Anuluj"]
            button="Zacznij od początku     ↵"
        default:
            title="Przerwa"
            paint(graphicsLink.minX,graphicsLink.minY,184,37,teal,9)
            label("G    Grafika",graphicsLink.midX,graphicsLink.minY+9,15,white,.bold,0.5)
            lines=["WASD   Ruch    •    Shift   Bieg    •    M   Mapa","Mysz lub strzałki   Widok    •    E   Akcja","U   Dźwięk   \(g.muted ? "wył.":"wł.")    •    ⌘Q   Zakończ","N   Nowa gra    •    Zapis automatyczny"]
            button="Wróć do gry     ↵"
        }
        label(title,a+31,b+73,32,white,.bold)
        for (i,text) in lines.enumerated() {label(text,a+33,b+143+Double(i)*35,16,i==3 ? mint:mist,.medium)}
        primary(button,a+31,b+306,428)
    }
    func marker(_ m:Mark) {
        let (p,front)=world.project(xyz(m.p,m.height),bounds.size)
        let rel=m.p-P(world.eye.x,world.eye.z)
        let d=game.s.mode == .rope ? abs(game.s.height-m.height):distance(m.p,game.s.mode == .drive ? game.s.van:(game.s.mode == .foot ? game.s.pos:game.farm.p+game.inside))
        var a=clamp(p.x,110,w-110),b=clamp(p.y-56,142,h-155)
        var str=game.s.mode == .rope ? String(format:"Ubytek  •  %+.1f m",m.height-game.s.height):m.name+"  "+String(Int(d.rounded()))+" m"
        if !front || p.x<30 || p.x>w-30 {
            let left=dot(rel,right(world.yaw))<0
            a=left ? 113:w-113;b=y;str=left ? "◀  "+str:str+"  ▶"
        } else {
            segment(P(a,b+17),P(a,b+33),yellow,2);dotAt(P(a,b+34),5,yellow)
        }
        paint(a-103,b-15,206,32,ink,10,0.91)
        label(str,a,b-8,14,yellow,.bold,0.5)
    }
    var liftRect:NSRect {NSRect(x:w-158,y:y-80,width:129,height:150)}
    func liftDirection(_ point:NSPoint)->Double {
        if liftRect.contains(point) {return point.y<liftRect.midY ? 1:-1}
        for direction in [-1.0,1.0] {
            let center=xyz(game.farm.p+P(0.76,-0.795),Double(world.platform.simdPosition.y)+(direction>0 ? 0.06:-0.24))
            let (q,visible)=world.project(center,bounds.size)
            if visible && distance(q,P(point.x,point.y))<h*0.085 {return direction}
        }
        return 0
    }
    func inventory() {
        let g=game,a=x-345,b=y-225
        paint(0,0,w,h,ink,0,0.44)
        paint(a,b,690,450,ink,21,0.97)
        logo(P(a+43,b+42),16,mint)
        label("Ekwipunek",a+74,b+25,25,white,.bold)
        label("TAB    Zamknij",a+661,b+31,13,mist,.semibold,1,true)
        label("DOSTĘP LINOWY",a+31,b+85,13,mint,.bold,0,true)
        label("WIADRO SERWISOWE",a+382,b+85,13,mint,.bold,0,true)
        for i in gearNames.indices {
            let v=b+114+Double(i)*42
            paint(a+26,v,325,37,0x18394a,8)
            gearSymbol(i,P(a+49,v+18),g.s.kit ? mint:yellow)
            label(gearNames[i],a+73,v+9,15,white,.bold)
            label(gearLabels[i],a+338,v+10,13,mist,.medium,1)
        }
        for i in bucketNames.indices {
            let v=b+114+Double(i)*42,chosen=(g.inspecting ? g.instrument:g.toolIndex)==i
            paint(a+375,v,286,38,chosen ? teal:0x18394a,9)
            paint(a+383,v+5,28,28,ink,6)
            label(String(i+1),a+397,v+9,15,mint,.bold,0.5)
            label(bucketNames[i],a+423,v+9,16,white,.semibold)
        }

        label(g.s.kit ? "Zestaw przy postaci":(g.s.load>0 ? "Załadowano do busa  •  "+String(g.s.load)+"/4":"Sprzęt czeka na regale"),a+31,b+391,16,yellow,.semibold)
        label(g.rigged ? "Stanowisko gotowe":"Stanowisko niegotowe",a+657,b+391,14,mint,.medium,1)
    }
    func repair() {
        let s=game.s
        paint(22,21,348,104,ink,16,0.93)
        label(s.phase==4 ? "ŁOPATA B   /   KONTROLA":"ŁOPATA B   /   "+String(s.phase+1)+" Z 4",40,37,13,mint,.bold,0,true)
        label(actions[s.phase],40,62,18,white,.bold)
        paint(40,100,262,6,0x355468,3)
        paint(40,100,262*(s.phase==4 ? 1:Double(s.done.count)/Double(spots.count)),6,mint,3)
        paint(w-248,21,226,79,ink,14,0.94)
        label("Jakość   "+String(game.grade)+"%",w-229,34,17,game.traceCount>0 ? yellow:mint,.bold)
        label("Ślady poza ubytkiem   "+String(game.traceCount),w-229,63,13,white,.semibold)
        if game.traceCount>0 {
            paint(w-309,109,287,64,ink,12,0.91)
            label("Farba → szczotka",w-294,119,14,mist,.semibold)
            label("Rysa → szpachelka → wałek",w-294,143,14,mist,.semibold)
        }
        label(s.phase==4 ? "100%":String(s.done.count*100/spots.count)+"%",354,94,13,mint,.bold,1,true)
        for i in 0..<4 {
            let a=x-314+Double(i)*158,active=game.toolIndex==i
            paint(a,h-98,151,41,active ? teal:ink,10,0.94)
            label(String(i+1),a+13,h-87,15,active ? white:mint,.bold)
            label(bucketNames[i],a+35,h-86,14,white,.semibold)
        }
        paint(x-276,h-48,552,32,ink,10,0.89)
        let hint = !game.onBlade(game.aimPoint) ? "Poza łopatą  •  Wyceluj w powierzchnię":s.phase==4 ? "Popraw ślady lub naciśnij E, żeby zakończyć":game.toolIndex==s.phase ? "Przytrzymaj LPM i prowadź po śladzie   •   Tab   Wiadro   •   Esc   Liny":"Wybierz "+String(s.phase+1)+"   •   "+bucketNames[s.phase]
        label(hint,x,h-40,13,game.toolIndex==s.phase ? white:yellow,.bold,0.5)
        dotAt(P(x,y),5,ink);dotAt(P(x,y),3,mint)
    }
    override func draw(_ dirtyRect:NSRect) {
        let g=game,s=g.s
        if g.panel == .graphics {graphicsMenu();return}
        if g.panel == .intro {intro();return}
        if g.panel == .inventory {inventory();return}
        if g.panel != .none {modal();return}
        if reportCode != nil {reportCode=nil;reportPhoto=nil}
        if g.inspecting {inspectionHUD();return}
        if s.mode == .repair {repair();return}
        paint(21,21,372,89,ink,16,0.92)
        logo(P(49,47),12,mint)
        label(g.complete ? "WINDWORKS   /   3 Z 3":g.farm.code+"    /    \(s.job+1) Z 3",73,39,13,mint,.bold,0,true)
        label(g.objective,39,68,17,white,.bold)
        paint(w-221,21,200,65,ink,14,0.91)
        label("\(s.cash) zł",w-38,32,17,white,.bold,1)
        label(String(format:"WIATR   %.1f m/s",g.wind),w-38,57,12,mint,.bold,1,true)
        if let m=g.target {marker(m)}
        var hint="WASD   Ruch     Shift   Bieg     V   Kamera     Tab   Ekwipunek     M   Mapa     Esc   Pauza"
        switch s.mode {
        case .drive:
            if g.cabin {
                paint(0,h-70,w,71,ink,0)
                dotAt(P(x-65,h+47),125,navy);dotAt(P(x-65,h+47),105,ink)
            }
            mapView(false)
            paint(22,h-157,172,78,ink,15,0.94)
            label("\(Int(abs(g.speed)*3.6))",43,h-145,40,white,.bold,0,true)
            label("km/h",176,h-122,14,mint,.semibold,1)
            hint="W / S   Gaz i cofanie     A / D   Skręt     Spacja   Hamulec     C   Kamera     M   Mapa"
        case .foot:
            if !g.third {dotAt(P(x,y),4,ink,0.65);dotAt(P(x,y),2.6,white)}
            if let i=g.coworker {
                paint(22,169,215,36,ink,10,0.9)
                label("T   Rozmowa  •  "+crew[i].name,36,178,14,mint,.semibold)
            }
            if s.active && !s.fixed && !s.kit {
                paint(22,119,204,38,ink,10,0.87)
                label("Załadunek    \(s.load) / 4",40,129,14,mint,.semibold)
            }
        case .rope,.top,.roof,.hatch,.passage,.lobby,.lift,.down:
            paint(21,119,205,105,ink,13,0.92)
            label(String(format:"%.1f m",s.height),39,131,27,white,.bold,0,true)
            let targetHeight = s.mode == .rope ? (s.fixed ? 0:g.damage):(s.fixed ? 0:(s.mode == .roof || s.mode == .hatch || s.mode == .top || s.mode == .passage ? g.ropeTop:g.farm.h))
            label("Cel   \(Int(targetHeight)) m",39,172,15,yellow,.bold)
            label(s.mode == .rope ? (s.stable ? "Stabilizacja • wł.":String(format:"Liny   %.1f m/s",abs(g.cableSpeed))):(s.mode == .roof ? "Dach gondoli":"Wieża  /  "+g.farm.code),39,196,13,mist)
            hint=s.mode == .rope ? "Z / Q   Dół i góra     A / D   Na boki     R   Blokada     V   Kamera     Tab   Wiadro":"V   Kamera     Esc   Pauza"
            if s.mode == .hatch {hint="W   Na dach     S   Do gondoli     Mysz   Widok"}
            if s.mode == .passage {
                paint(x-144,h-87,288,6,ink,3)
                paint(x-144,h-87,288*g.passage,6,mint,3)
            }
            if s.mode == .lobby || s.mode == .top || s.mode == .roof {
                hint="WASD   Ruch     Mysz   Widok     V   Kamera     Tab   Ekwipunek     Esc   Pauza"
                var target=P.zero,name="Platforma"
                if s.mode == .lobby {
                    if !s.outside {target=consolePoint;name="Komputer"}
                    if s.fixed {target=P(0,2.55);name="Wyjście"}
                } else if s.mode == .roof {
                    target=s.fixed ? hatchPoint:(g.rigged ? edgePoint:stationPoint)
                    name=s.fixed ? "Właz do gondoli":(g.rigged ? "Krawędź":"Stanowisko")
                } else if !s.fixed {target=hatchPoint;name="Drabina na dach"}
                let y=s.mode == .roof ? g.ropeTop-0.63:(s.mode == .top ? g.farm.h-0.18:1.55)
                if distance(target,g.inside)>0.88 {marker(Mark(g.farm.p+target,name,y))}
            }
            if s.mode == .lift || s.mode == .down {
                hint=s.ladder ? "W / S   Wspinanie     E   Wysiądź na przystanku     V   Kamera":"W / S lub LPM   Ruch     PPM   Widok     V   Kamera"
                if !s.ladder {
                    for i in 0...1 {
                        let top=liftRect.minY+Double(i)*75,active=g.liftAxis==(i==0 ? 1:-1)
                        paint(liftRect.minX,top,129,69,active ? teal:ink,14,0.96)
                        label(i==0 ? "▲   Góra":"▼   Dół",liftRect.midX,top+22,18,active ? white:mint,.bold,0.5)
                    }
                }
            }
            if s.mode == .rope && !s.fixed && !g.nearPatch && !g.grounded {marker(Mark(g.farm.p+P(0,7.8),"Ubytek",g.damage))}
        default: break
        }
        paint(x-326,h-53,652,35,ink,11,0.88)
        label(hint,x,h-44,13,white,.semibold,0.5)
        if !g.prompt.isEmpty {
            paint(x-184,h-119,368,47,ink,14,0.96);label(g.prompt,x,h-106,17,mint,.bold,0.5)
        }
        if g.timeout>0 {
            paint(x-206,126,412,39,ink,12,0.9);label(g.message,x,136,14,white,.semibold,0.5)
        }
    }
}
