import Foundation
import simd

typealias P = SIMD2<Double>
typealias V = SIMD3<Double>
let pi = Double.pi
func clamp(_ x: Double,_ lo: Double,_ hi: Double) -> Double { max(lo,min(hi,x)) }
func dir(_ yaw: Double) -> P { P(sin(yaw),-cos(yaw)) }
func right(_ yaw: Double) -> P { P(cos(yaw),sin(yaw)) }
func angle(_ v: P) -> Double { atan2(v.x,-v.y) }
func wrap(_ a: Double) -> Double { atan2(sin(a),cos(a)) }
func xyz(_ p: P,_ y: Double) -> V { V(p.x,y,p.y) }
struct Farm {
    let code: String, p: P, h: Double, loss: Double, pay: Int
    var door: P { p + P(0,4.2) }
}
let farms = [Farm(code:"WT-014",p:P(10,-180),h:108,loss:12,pay:4800),
             Farm(code:"WT-008",p:P(-285,-455),h:90,loss:18,pay:3500),
             Farm(code:"WT-021",p:P(295,-660),h:136,loss:25,pay:6200)]
let terminal = P(-12,324)
let rack = P(-6.5,324)
let tools = ["Torba linowa","Szlifierka","Zestaw naprawczy","Aparat"]
let work = ["Oczyszczanie","Szlifowanie","Wypełnianie","Malowanie"]
let roads = [-445.0,-650.0]
func road(_ p:P) -> Bool {
    abs(p.x)<4.8 || roads.contains { abs($0-p.y)<4.8 && abs(p.x)<340 } ||
    (p.x > -22 && p.x < 9 && p.y>307 && p.y<350) || farms.contains {distance($0.p,p)<16}
}
let trees:[P] = {
    var r = RNG()
    return (0..<1050).compactMap { _ in
        let p = P(r.d(-975,975),r.d(-975,975))
        if blocked(p,3) || abs(p.x)<13 || roads.contains(where:{abs($0-p.y)<14}) || farms.contains(where:{ distance($0.p,p)<42 }) || distance(p,terminal)<55 {return nil}
        return p
    }
}()
struct RNG {
    var state: UInt64 = 316
    mutating func d(_ a:Double,_ b:Double) -> Double {
        state = state &* 6364136223846793005 &+ 1442695040888963407
        return a + (b-a)*Double(state>>32)/4294967296
    }
}
enum Mode:String,Codable {case foot,drive,lobby,lift,top,hatch,roof,passage,rope,inspect,repair,down}
enum Panel {case graphics,intro,none,inventory,pause,map,contract,report,paid,reset}
struct Progress:Codable {
    var schema:Int?=3,measured:Double?,traces:[Int:[Int:Trace]]?
    var returning:Bool?,room:P?,station:Bool?,stopTime:Double?,rigTime:Double?,tool:Int?
    var thirdPerson:Bool?, crossing:Double?, rotorStart:Double?
    var job = 0, cash = 0, active = false, fixed = false, photo = false
    var pos = P(-12,332.6), van = P(0,319), heading = 0.0, yaw = 0.0, pitch = -0.07
    var load = 0, hand = false, kit = false
    var mode = Mode.foot
    var height = 0.0, lateral = 0.0, stable = false, phase = 0
    var done = Set<Int>(), elapsed = 0.0, ladder = false, outside = false
}
struct Mark {
    let p:P, height:Double, name:String
    init(_ p:P,_ name:String,_ height:Double=1.65){self.p=p;self.height=height;self.name=name}
}
let spots:[P] = (0..<42).map { i in
    let t = Double(i)/41
    return P(0.13+0.74*t,0.5+0.22*sin(8*t)+0.085*sin(24*t))
}
final class Game {
    var graphics=Graphics(),settingsRow=0,settingsParent=Panel.pause
    var s = Progress(), panel = Panel.intro
    var keys = Set<UInt16>(), shift = false, cabin = false
    var strokeCells=Set<Int>()
    var pressed=false {didSet {if !pressed {strokeCells.removeAll(keepingCapacity:true)}}}
    var instrument=4,shotAt:Double?,raisedAt=0.0,traceRevision=0
    var capturePhoto:((String)->Void)?
    var liftButton=0.0
    var strideAmount=0.0, cableSpeed=0.0
    var third:Bool {s.thirdPerson ?? false}
    var passage:Double {s.mode == .passage ? (s.crossing ?? 0):((s.mode == .rope || s.mode == .repair || s.mode == .inspect) ? 1:0)}
    var speed = 0.0, clock = 0.0, bob = 0.0, swing = 0.0, impulse = 0.0
    var cursor = P(0.5,0.5), message = "", timeout = 0.0, muted = false
    var sound: (String)->Void = {_ in}
    var file:URL?, saved = false, saveTime = 0.0
    init(_ file:URL? = nil) {
        self.file = file
        if let url=graphicsFile,let data=try? Data(contentsOf:url),let quality=try? JSONDecoder().decode(Graphics.self,from:data),quality.valid {graphics=quality}
        if let file, let data = try? Data(contentsOf:file),let p = try? JSONDecoder().decode(Progress.self,from:data),
           (0...farms.count).contains(p.job), (0...4).contains(p.load), (0...4).contains(p.phase) {
            s=p; saved=true
            if p.mode == .lift || p.mode == .down || p.mode == .top || p.mode == .rope || p.mode == .repair {s.outside=true}
            if p.mode == .repair || p.mode == .rope {s.station=true}
            if p.schema == nil {
                if p.mode == .top {s.room = .zero}
                if p.mode == .repair || p.phase>0 {s.measured=damage}
                if p.mode == .passage {s.mode = .roof;s.height=ropeTop;s.room=edgePoint;s.yaw=0}
                s.schema=3
            }
            if p.mode == .repair {s.yaw=0;s.pitch=0}
            // A save from the original empty fields can now overlap a building.
            func nearby(_ p:P,_ car:Bool)->P {
                if allowed(p,car) {return p}
                for radius in 1...55 {for i in 0..<32 {
                    let q=p+dir(Double(i)*pi/16)*Double(radius)
                    if allowed(q,car) {return q}
                }}
                return car ? P(0,319):P(-12,332.6)
            }
            if blocked(s.van,2.4) {s.van=nearby(s.van,true)}
            if s.mode == .foot {s.pos=nearby(s.pos,false)}
        }
    }
    func save() {
        guard let file else {return}
        do {
            try FileManager.default.createDirectory(at:file.deletingLastPathComponent(),withIntermediateDirectories:true)
            try JSONEncoder().encode(s).write(to:file,options:.atomic);saved=true
        } catch { notify("Błąd zapisu gry") }
    }
    func notify(_ text:String){message=text; timeout=2.7}
    func beep(_ key:String="ok"){if !muted {sound(key)}}
    func show(_ p:Panel) {panel=p;liftButton=0;keys.removeAll();pressed=false;speed=0}
    var farm:Farm {farms[min(s.job,farms.count-1)]}
    var complete:Bool {s.job == farms.count}
    var wind:Double { 3.1 + s.height*0.022 + sin(s.elapsed*0.7)*0.75 }
    var damage:Double {farm.h-farm.loss}
    var offset:Double {(s.lateral+swing)*(s.mode == .passage ? ease(passage,0,1):1)}
    var nearPatch:Bool {abs(s.height-damage)<0.85 && abs(offset)<0.87}
    var rear:P {s.van-dir(s.heading)*2.65}
    var parked:Bool {distance(s.van,farm.door)<24}
    var target:Mark? {
        switch s.mode {
        case .drive:
            if complete || !s.active || s.load<4 && !s.kit {return Mark(P(0,319),"Baza")}
            if s.fixed {return Mark(s.van,"Postój")}
            if s.job>0 && abs(s.van.y-roads[s.job-1])>32 && abs(s.van.x)<22 {
                return Mark(P(0,roads[s.job-1]),s.job==1 ? "Skręć w lewo":"Skręć w prawo")
            }
            return Mark(farm.door,farm.code)
        case .foot:
            if complete {return nil}
            if !s.active {return atHub ? Mark(terminal,"Komputer",1.3):Mark(s.van,"Bus")}
            if s.fixed {return Mark(s.van,"Raport")}
            if s.hand {return Mark(rear,"Bagażnik",1.15)}
            if s.load<tools.count && !s.kit {return Mark(rack,tools[s.load],1.3)}
            if nearLine {return Mark(farm.p+P(0,ropeZ),"Liny")}
            if s.kit {return Mark(farm.door,"Wejście",2)}
            return parked ? Mark(rear,"Zabierz sprzęt",1.1) : Mark(s.van,"Bus")
        default: return nil
        }
    }
    var atHub:Bool { distance(s.van,P(0,319))<40 }
    var coworker:Int? {
        guard s.mode == .foot else {return nil}
        return crew.indices.first {distance(crew[$0].pose(s.elapsed).0,s.pos)<2.6}
    }
    var objective:String {
        if complete {return "Farma ukończona • swobodna jazda"}
        if !s.active {return atHub ? "Przyjmij zlecenie w biurze":"Wróć busem do bazy"}
        switch s.mode {
        case .lobby,.lift,.down,.passage,.top,.hatch,.roof:return towerGoal
        case .rope:
            if grounded {return "Wylądowano • odepnij liny"}
            if s.fixed {return "Zjedź na ziemię lub wróć na dach"}
            if documented && s.stable && overBlade {return "Praca na powierzchni łopaty"}
            if !nearPatch {return "Ustaw się przy uszkodzeniu"}
            if !s.stable {return "Ustabilizuj pozycję"}
            return documented ? "Napraw powierzchnię":"Udokumentuj uszkodzenie"
        case .inspect:return "Dokumentacja"
        case .repair: return work[min(3,s.phase)]
        case .drive: return parked ? "Zatrzymaj bus i wysiądź":"Dojedź do turbiny "+farm.code
        case .foot:
            if s.fixed {return "Wyślij raport przy busie"}
            if s.kit {return "Wejdź do wieży "+farm.code}
            if s.load==4 {return parked ? "Odbierz sprzęt z bagażnika":"Wsiądź do busa"}
            return s.hand ? "Załaduj sprzęt do busa":"Weź sprzęt z regału"
        }
    }
    func near(_ p:P,_ radius:Double=3.0)->Bool {distance(p,s.pos)<radius}
    var prompt:String {
        switch s.mode {
        case .foot:
            if !s.active && !complete && atHub && near(terminal) {return "E   Otwórz komputer"}
            if s.active && !s.fixed && !s.kit && !s.hand && s.load<4 && near(rack) {return "F   Weź • "+tools[s.load]}
            if s.hand && near(rear,3.8) {return "G   Załaduj • "+tools[s.load]}
            if nearLine {return "E   Wróć na liny"}
            if s.kit && near(farm.door,4.6) {return "E   Wejdź do wieży"}
            if near(s.van,5.3) {
                if s.fixed {return "E   Wypełnij raport"}
                if parked && s.load==4 && !s.kit && s.active && near(rear,3.8) {return "F   Zabierz wyposażenie"}
                if !s.hand {return "E   Wsiądź do busa"}
            }
            return ""
        case .drive:
            if abs(speed)<2 {return "E   Wysiądź"}
            if s.active && distance(s.van,farm.door)<44 {return "Spacja   Hamuj przy turbinie"}
            return ""
        case .lobby,.lift,.down,.passage,.top,.hatch,.roof:return towerPrompt
        case .rope:
            if grounded {return "E   Odepnij liny     /     Q   W górę"}
            if s.fixed {return s.stable ? "R   Odblokuj pozycję":"Z   Na ziemię     /     Q   Na dach"}
            if s.stable && documented && overBlade {return "E   Praca na łopacie"}
            if !nearPatch {return s.stable ? "R   Odblokuj pozycję":(abs(offset)>0.85 ? "A / D   Przesuń się do środka":(s.height>damage ? "Z   Zjeżdżaj":"Q   Podciągaj się"))}
            return !s.stable ? "R   Stabilizacja" : (documented ? "E   Rozpocznij naprawę":"E   Aparat i dalmierz")
        default:return ""
        }
    }
    func key(_ n:UInt16) {
        if panel == .graphics {graphicsKey(n);return}
        if n==5 && (panel == .pause || panel == .intro) {openGraphics();return}
        if n==48 && (panel == .none || panel == .inventory) {
            show(panel == .inventory ? .none:.inventory);return
        }
        if let i=toolKeys.firstIndex(of:n),panel == .inventory || (panel == .none && (s.mode == .repair || inspecting || s.mode == .rope)) {
            selectTool(i);return
        }
        if n==46 && (panel == .none || panel == .map) {show(panel == .map ? .none:.map);return}
        if n==50 || n==32 {muted.toggle();notify(muted ? "Dźwięk wyłączony":"Dźwięk włączony");return}
        if n==53 {
            if panel == .intro {return}
            if panel == .reset {show(.pause);return}
            if panel != .none {show(.none);return}
            if s.mode == .repair || inspecting {s.mode = .rope;pressed=false;timeout=0;return}
            show(.pause); save(); return
        }
        if panel != .none {
            if panel == .pause && n==45 {show(.reset);return}
            guard [36,49,14,76].contains(n) else {return}
            switch panel {
            case .contract: s.active=true; s.yaw=angle(rack-s.pos); notify("Przyjęto zlecenie "+farm.code)
            case .report:
                s.cash += farm.pay; s.job+=1; s.active=false; s.fixed=false; s.kit=false;s.load=0
                s.photo=false;s.measured=nil;shotAt=nil;s.phase=0;s.done=[];s.outside=false;s.rotorStart=nil;s.crossing=nil;s.station=nil;s.stopTime=nil;s.tool=nil;s.rigTime=nil
                show(.paid);save();beep("pay");return
            case .paid:
                s.van=P(0,319);s.heading=0;s.pos=P(-12,332.6);s.yaw=0;s.pitch = -0.07
            case .reset: s=Progress();traceRevision+=1;shotAt=nil;cabin=false;resetMotion()
            default: break
            }
            show(.none);save();beep();return
        }
        if n==9 && s.mode != .drive && s.mode != .repair && !inspecting {
            s.thirdPerson = !third;save();return
        }
        if n==17,let i=coworker {notify(crew[i].tip);timeout=4.5;return}
        if n==8 && s.mode == .drive {cabin.toggle();return}
        if n==15 && s.mode == .rope && !grounded {
            s.stable.toggle();cableSpeed=0; if s.stable {s.lateral=offset;swing=0;impulse=0};beep();return
        }
        if n==49 && s.mode == .rope && !s.stable && !grounded {impulse+=impulse>0 ? -1.8:1.8;return}
        guard [14,3,5,37].contains(n) else {return}
        switch s.mode {
        case .foot:
            if !s.active && !complete && atHub && near(terminal) {show(.contract)}
            else if s.active && !s.fixed && !s.kit && !s.hand && s.load<4 && near(rack) {
                s.hand=true;s.yaw=angle(rear-s.pos);s.pitch = -0.06
            } else if s.hand && near(rear,3.8) {
                s.hand=false;s.load+=1;notify("Załadowano • \(s.load)/4")
                if s.load<4 {s.yaw=angle(rack-s.pos)}
            } else if nearLine {
                s.mode = .rope;s.height=0;s.yaw=0;s.pitch=0.18;s.stable=false;resetMotion()
            } else if s.kit && near(farm.door,4.6) {
                enterTower()
            } else if near(s.van,5.3) && !s.hand {
                if s.fixed {show(.report)}
                else if parked && s.load==4 && !s.kit && s.active && near(rear,3.8) {
                    s.kit=true;s.yaw=angle(farm.door-s.pos);notify("Sprzęt skompletowany")
                } else if s.active && s.load<4 && !s.kit {notify("Brakuje sprzętu • wróć do regału");return}
                else {s.mode = .drive;speed=0;s.yaw=s.heading;s.pitch=0}
            } else {return}
        case .drive:
            if abs(speed)>=2 {notify("Zwolnij przed wyjściem");return}
            var found=false
            for i in 0..<24 {
                let p = s.van + dir(s.heading+pi+Double(i)*pi/12)*3.9
                if allowed(p,false) {s.pos=p;found=true;break}
            }
            guard found else {notify("Brak miejsca • przestaw bus"); return}
            s.mode = .foot;speed=0
            s.yaw=s.heading;s.pitch = -0.13
        case .lobby,.top,.roof,.lift,.down:towerAction(n);return
        case .rope:
            if grounded {releaseLine()}
            else if s.stable && !s.fixed && (nearPatch || (documented && overBlade)) {
                if documented {beginRepair()} else {beginInspection(s.photo ? 5:4)}
            } else {return}
        case .repair:
            if s.phase==4 {finishBlade()} else {return}
        case .inspect:
            if documented {beginRepair()} else {useInstrument()}
        default: return
        }
        save();beep()
    }
    func allowed(_ p:P,_ car:Bool) -> Bool {
        let r = car ? 2.4:0.33
        if max(abs(p.x),abs(p.y))>985-r {return false}
        if farms.contains(where:{distance($0.p,p)<3.35+r}) {return false}
        if blocked(p,r) {return false}
        if !car {
            let v=p-s.van
            if abs(dot(v,right(s.heading)))<1.46 && abs(dot(v,dir(s.heading)))<2.88 {return false}
        }
        for t in trees where abs(t.x-p.x)<r+0.42 && distance(t,p)<r+0.42 {return false}
        return true
    }
    func axis(_ a:UInt16,_ b:UInt16)->Double {(keys.contains(a) ? 1:0)-(keys.contains(b) ? 1:0)}
    func look(_ dx:Double,_ dy:Double) {
        if panel != .none {return}
        s.yaw+=dx;s.pitch=clamp(s.pitch-dy,-1.45,1.48)
        if s.mode == .repair || inspecting {s.yaw=clamp(s.yaw,-0.61,0.61);s.pitch=clamp(s.pitch,-0.52,0.52)}
        if s.mode == .rope && third {s.yaw=clamp(wrap(s.yaw),-1.42,1.42)}
        if s.mode == .drive {s.yaw=s.heading+clamp(wrap(s.yaw-s.heading),-1.6,1.6);s.pitch=clamp(s.pitch,-0.65,0.25)}
    }
    func step(_ dt:Double) {
        clock+=dt;timeout-=dt
        guard panel == .none else {return}
        s.elapsed+=dt;saveTime+=dt
        if saveTime>8 {save();saveTime=0}
        look(axis(124,123)*dt*1.65,axis(125,126)*dt*1.35)
        let f=axis(13,1), side=axis(2,0)
        switch s.mode {
        case .foot:
            let delta=(dir(s.yaw)*f+right(s.yaw)*side)*(dt*(shift ? 7.3:3.85)/max(1,hypot(f,side)))
            if allowed(s.pos+P(delta.x,0),false) {s.pos.x+=delta.x}
            if allowed(s.pos+P(0,delta.y),false) {s.pos.y+=delta.y}
            strideAmount+=((length(delta)>0 ? 1.0:0)-strideAmount)*min(1,dt*11)
            bob+=length(delta)*2.3
        case .drive:
            let limit = road(s.van) ? 31.0:13.0
            let desired = f>0 ? limit : (f<0 ? -8:0)
            let accel = keys.contains(49) ? 30.0:(f*speed<0 ? 17:(f==0 ? 5:9))
            speed+=clamp((keys.contains(49) ? 0:desired)-speed,-accel*dt,accel*dt)
            let turn=side*dt*clamp(speed/4,-1,1)*1.48/(1+abs(speed)*0.027)
            s.heading+=turn;s.yaw+=turn
            if abs(speed)>2 {s.yaw+=wrap(s.heading-s.yaw)*dt*2.7;s.pitch*=1-dt*3}
            let p=s.van+dir(s.heading)*speed*dt
            if allowed(p,true) {s.van=p} else {speed=0}
        case .hatch:moveHatch(dt)
        case .lobby,.top,.roof:walkInside(dt,f,side)
        case .lift,.down:manualLift(dt)
        case .passage:throughHatch(dt)
        case .rope:stepRopes(dt,side)
        case .inspect:break
        case .repair:
            if pressed {brush(repairAim)} else {cursor=repairAim}
        }
    }
}
