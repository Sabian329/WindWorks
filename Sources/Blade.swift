import Foundation
import simd

func bladeProfile(_ length:Double)->[(Double,Double)] {
    [(2.13,1.05),(4,1.05),(10,2.08),(length*0.65,1.05),(length*0.84,0.7),(length-1,0.35),(length,0.09)]
}
func bladeWidth(_ f:Farm,_ depth:Double)->Double {
    let shape=bladeProfile(f.h*0.47)
    for (a,b) in zip(shape,shape.dropFirst()) where depth>=a.0 && depth<=b.0 {
        return a.1+(b.1-a.1)*(depth-a.0)/(b.0-a.0)
    }
    return 0
}

enum Trace:Int,Codable {
    case scratch, filler, paint
    var tint:Int {[0x6d5444,0xe3aa6c,0x71c8d6][rawValue]}
}
let cell=0.105
func cellPoint(_ id:Int)->P {P(Double(id%100-50)*cell,Double(id/100)*cell)}
let toolKeys:[UInt16]=[18,19,20,21,23,22]
extension Game {
    var documented:Bool {s.photo && s.measured != nil}
    var inspecting:Bool {s.mode == .inspect}
    var overBlade:Bool {bladeWidth(farm,farm.h-s.height)>0}
    var traceCount:Int {s.traces?[s.job]?.count ?? 0}
    var grade:Int {100-min(95,traceCount)}
    var aimPoint:P {surfacePoint(repairAim)}
    func surfacePoint(_ p:P)->P {P((p.x-0.5)*2,farm.loss+(p.y-0.5)*1.3)}
    func onBlade(_ p:P)->Bool {abs(p.x)<bladeWidth(farm,p.y)}
    var aimHeight:Double {farm.h-aimPoint.y}
    var aimed:Bool {
        onBlade(aimPoint) && spots.contains {distance(surfacePoint($0),aimPoint)<0.14}
    }
    var cameraTime:Double {s.elapsed-(shotAt ?? -100)}
    var measuredText:String {
        if let n=s.measured {return String(format:"%.2f m",n)}
        return "—"
    }
    func beginInspection(_ tool:Int) {
        s.mode = .inspect;instrument=tool
        s.yaw=0;s.pitch=0;pressed=false;timeout=0
        raisedAt=s.elapsed
    }
    func beginRepair() {
        s.mode = .repair;s.yaw=0;s.pitch=0;pressed=false;timeout=0
        cursor=repairAim
    }
    func useInstrument() {
        guard inspecting && panel == .none else {return}
        if instrument==4 {
            guard cameraTime>0.56 else {return}
            shotAt=s.elapsed;beep("photo")
            let inFrame=abs(aimPoint.x)<0.73 && abs(aimHeight-damage)<0.55
            if !inFrame {notify("Umieść ubytek w środku kadru");return}
            s.photo=true
            notify("Zdjęcie dodane do raportu")
            capturePhoto?(farm.code)
        } else {
            guard aimed else {notify("Skieruj czerwony punkt na uszkodzenie");return}
            s.measured=aimHeight
            beep();notify("Wysokość uszkodzenia  •  "+measuredText)
        }
        save()
    }
    func selectTool(_ i:Int) {
        if panel == .inventory {show(.none)}
        pressed=false
        if i<4 {
            s.tool=i
            if inspecting && documented {beginRepair()}
        } else if (s.mode == .rope || inspecting || s.mode == .repair) && s.stable && nearPatch && !s.fixed {
            if inspecting {instrument=i;raisedAt=s.elapsed;timeout=0}
            else {beginInspection(i)}
        } else {notify("Ustabilizuj pozycję przy ubytku")}
    }
    // Positions are stored in the local coordinates of the blade, including after a restart.
    func affectSurface(from start:P,to finish:P) {
        let a=surfacePoint(start),b=surfacePoint(finish)
        let steps=max(1,Int(ceil(distance(a,b)/(cell*0.5))))
        let radius=[0.23,0.17,0.17,0.17][toolIndex]
        var changed=false
        for i in 0...steps {
            let p=a+(b-a)*Double(i)/Double(steps)
            if !onBlade(p) {continue}
            let x=Int((p.x/cell).rounded()),y=Int((p.y/cell).rounded())
            for j in (y-2)...(y+2) {for k in (x-2)...(x+2) {
                let id=j*100+k+50,q=cellPoint(id)
                guard distance(q,p)<=radius,abs(q.x)+cell*0.5<bladeWidth(farm,q.y) else {continue}
                if !strokeCells.insert(id).inserted || spots.contains(where:{distance(surfacePoint($0),q)<0.24}) {continue}
                let old=s.traces?[s.job]?[id]
                let next:Trace?
                switch toolIndex {
                case 0:next=old == .paint ? nil:old
                case 1:next = .scratch
                case 2:next=old == .scratch ? .filler:old
                default:next=old == .filler ? nil:(old == .scratch ? .scratch:.paint)
                }
                if next != old {
                    if s.traces==nil {s.traces=[:]}
                    s.traces![s.job,default:[:]][id]=next
                    changed=true
                }
            }}
        }
        if changed {traceRevision+=1}
    }
    func finishBlade() {
        s.fixed=true;s.mode = .rope;s.pitch = -0.31;s.yaw=0;s.stable=false
        notify("Gotowe • Z na ziemię lub Q na dach")
    }
    func brush(_ p:P) {
        guard s.mode == .repair && panel == .none && pressed else {return}
        let a=cursor,line=p-a
        cursor=p
        affectSurface(from:a,to:p)
        guard toolIndex==s.phase, s.phase<4 else {return}
        for (i,q) in spots.enumerated() {
            let v=P(1.7,1.0),t=clamp(dot((q-a)*v,line*v)/max(0.00001,length_squared(line*v)),0,1)
            if length((q-a-line*t)*v)<0.119 {s.done.insert(i)}
        }
        if s.done.count==spots.count {
            s.phase+=1;s.done=[];pressed=false;beep("pay")
            if s.phase==4 && traceCount==0 {finishBlade()}
            save()
        }
    }
}
