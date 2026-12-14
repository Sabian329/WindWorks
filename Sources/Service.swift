import Foundation
import simd

let gearNames=["Vertik Pro","IDra S","Ascentix","RopeX 160","Grillonix","Vertexa"]
let gearLabels=["Uprząż","Przyrząd zjazdowy","Przyrząd zaciskowy","Liny","Lonża","Kask"]
let bucketNames=["Szczotka","Szlifierka","Szpachelka","Wałek","Aparat","Dalmierz laserowy"]
let actions=["Usuń osad szczotką","Oszlifuj krawędzie","Wypełnij ubytek","Nałóż powłokę wałkiem","Sprawdź powierzchnię"]
let consolePoint=P(-1.48,-1.55)
let stationPoint=P(-1.57,4.25)
let bladePlane=7.82
extension Game {
    var inside:P {s.room ?? .zero}
    var stopped:Bool {s.outside && s.elapsed-(s.stopTime ?? -10)>=2.5}
    var rigged:Bool {s.station ?? (s.mode == .rope || s.mode == .repair)}
    var toolIndex:Int {s.tool ?? 0}
    var atConsole:Bool {distance(inside,consolePoint)<1.94}
    var onPlatform:Bool {length(inside)<1.29}
    var atExit:Bool {inside.y>1.91}
    var atStation:Bool {distance(inside,stationPoint)<1.45}
    var atHatch:Bool {distance(inside,hatchPoint)<1.18}
    var atEdge:Bool {distance(inside,edgePoint)<0.89}
    var liftAxis:Double {liftButton != 0 ? liftButton:axis(13,1)}
    var repairAim:P {
        let d=ropeZ-bladePlane
        let yaw=clamp(s.yaw,-0.65,0.65)
        return P(0.5+(offset+tan(yaw)*d)/2,0.5-(s.height-damage+tan(s.pitch)*d/cos(yaw))/1.3)
    }
    var towerGoal:String {
        switch s.mode {
        case .lobby:
            if s.fixed {return "Wyjdź z wieży i wróć do busa"}
            if !s.outside {return "Zatrzymaj turbinę przy komputerze"}
            return stopped ? "Wybierz windę lub drabinę":"Wirnik zwalnia…"
        case .lift,.down:return s.ladder ? "Drabina • W / S":"Winda • przytrzymaj kierunek"
        case .top:
            if s.fixed {return "Wróć do windy lub drabiny"}
            return "Znajdź drabinę na dach"
        case .hatch:return "Przejdź przez właz dachowy"
        case .roof:return s.fixed ? "Wróć do włazu":(rigged ? "Podejdź do krawędzi dachu":"Przygotuj stanowisko na dachu")
        default:return "Przejście nad wirnikiem"
        }
    }
    var towerPrompt:String {
        switch s.mode {
        case .lobby:
            if !s.outside && atConsole {return "E   STOP • komputer turbiny"}
            if atExit {return "E   Wyjdź z wieży"}
            if stopped && onPlatform {return "E   Winda     /     L   Drabina"}
        case .lift,.down:
            if s.height==0 || s.height==farm.h {return "E   Wysiądź"}
            return s.ladder ? "W / S   Wspinaj się lub zejdź":"W / S   Góra i dół"
        case .top:
            if atHatch {return "E   Drabina na dach"}
            if onPlatform {return "E   Winda     /     L   Drabina"}
        case .hatch:return "W   Na dach     /     S   Do gondoli"
        case .roof:
            if rigged && atEdge {return "E   Przejdź na liny"}
            if !rigged && atStation {return "E   Załóż stanowisko linowe"}
            if atHatch {return "E   Drabina do gondoli"}
        case .passage:return "Z   Na liny     /     Q   Na dach"
        default:break
        }
        return ""
    }
    func enterTower() {
        s.mode = .lobby;s.room=P(-1.31,1.86);s.height=0;s.yaw = -0.05;s.pitch = -0.07
        keys.removeAll()
    }
    func ride(_ ladder:Bool) {
        s.mode = .lift;s.ladder=ladder;s.room = .zero
        s.yaw=ladder ? pi:0;s.pitch=ladder ? 0.34:-0.08
    }
    func towerAction(_ key:UInt16) {
        switch s.mode {
        case .lobby:
            if !s.outside && atConsole {
                s.outside=true;s.stopTime=s.elapsed;s.rotorStart=s.elapsed*0.42+Double(s.job)+0.26
                notify("STOP • "+farm.code)
            } else if atExit {
                s.mode = .foot;s.kit = !s.fixed;s.yaw=angle(s.van-s.pos);s.pitch = -0.1
            } else if onPlatform && stopped {ride(key==37)}
            else {notify(stopped ? "Podejdź do platformy":"Najpierw zatrzymaj wirnik");return}
        case .lift,.down:
            guard s.height==farm.h || s.height==0 else {return}
            s.room = .zero;s.mode=s.height==0 ? .lobby:.top
            if s.mode == .top {s.yaw=0;s.pitch = -0.13}
            else {s.yaw=pi;s.pitch = -0.06}
        case .top:
            if atHatch {s.mode = .hatch;s.room=hatchPoint;s.yaw=pi;s.pitch=0.76}
            else if onPlatform {ride(key==37)}
            else {return}
        case .roof:
            if rigged && atEdge {
                s.mode = .passage;s.crossing=0;s.returning=false;s.yaw=pi;s.pitch = -0.37
                resetMotion();s.stable=false
            } else if !rigged && atStation {
                s.station=true;s.rigTime=s.elapsed;notify("Stanowisko gotowe • podejdź do krawędzi")
            } else if atHatch {
                s.mode = .hatch;s.room=hatchPoint;s.yaw=pi;s.pitch = -0.65
            } else {return}
        default:return
        }
        keys.removeAll();liftButton=0;save();beep()
    }
    func walkInside(_ dt:Double,_ f:Double,_ side:Double) {
        let delta=(dir(s.yaw)*f+right(s.yaw)*side)*(dt*2.35/max(1,hypot(f,side)))
        func valid(_ p:P)->Bool {
            if s.mode == .lobby {
                return length(p)<2.78 && distance(p,consolePoint)>0.51 && !(p.y>0.96 && p.y<1.53 && abs(p.x)<0.53)
            }
            if s.mode == .roof {
                if abs(p.x)>2.28 || p.y < -6.5 || p.y>4.98 || distance(p,stationPoint)<0.47 {return false}
                if p.y < -0.9 && p.y > -5 && abs(p.x)>1.1 {return false}
                return !(abs(p.x)<0.85 && p.y>1.62 && p.y<3.26) && !(abs(p.x+1.06)<0.15 && abs(p.y-2.44)<0.91)
            }
            if p.y>0.42 {return abs(p.x)<1.11 && p.y<2.89}
            return p.y > -5.97 && abs(p.x)<2.03 && !(p.y < -2.63 && p.x < 0.75)
        }
        var p=inside
        for d in [P(delta.x,0),P(0,delta.y)] where valid(p+d) {p+=d}
        strideAmount+=((length(p-inside)>0 ? 1.0:0)-strideAmount)*min(1,dt*11)
        bob+=distance(p,inside)*2.8;s.room=p
    }
    func manualLift(_ dt:Double) {
        let y=s.height
        s.height=clamp(y+dt*liftAxis*(s.ladder ? 3.8:11.5),0,farm.h)
        if s.height != y && (s.height==0 || s.height==farm.h) {beep();save()}
    }
    func throughHatch(_ dt:Double) {
        let old=passage
        s.crossing=clamp(old+axis(6,12)*dt/1.82,0,1)
        if s.returning != true {s.yaw -= pi*(ease(passage,0.18,0.85)-ease(old,0.18,0.85))}
        if passage>=1 {
            s.mode = .rope;resetMotion();save()
        } else if passage<=0 && keys.contains(12) {
            s.mode = .roof;s.room=edgePoint;s.yaw=0;s.pitch = -0.05;save()
        }
    }
}
