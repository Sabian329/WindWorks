import SceneKit
import simd

let hatchPoint=P(0,2.44),edgePoint=P(0,4.93)
let roofRise=4.34, ropeZ=11.38
extension Game {
    var ropeTop:Double {farm.h+roofRise}
    var grounded:Bool {s.mode == .rope && s.height<=0.001}
    var ropeEye:Double {max(1.74,s.height)}
    var transferZ:Double {edgePoint.y+(ropeZ-edgePoint.y)*ease(passage,0,1)}
    var landing:P {farm.p+P(offset,ropeZ)}
    var nearLine:Bool {s.active && rigged && !s.fixed && distance(s.pos,farm.p+P(0,ropeZ))<2.8}
    func releaseLine() {
        var exitPoint=landing
        if !allowed(exitPoint,false) {
            for i in 1...8 {
                let p=landing+P(0,Double(i))
                if allowed(p,false) {exitPoint=p;break}
            }
        }
        s.pos=exitPoint;s.mode = .foot;s.kit = !s.fixed
        s.yaw=angle(s.van-s.pos);s.pitch = -0.07;s.stable=false
        resetMotion();keys.removeAll()
    }
    func resetMotion() {
        cableSpeed=0;impulse=0;swing=0;s.lateral=0
    }
    func stepRopes(_ dt:Double,_ side:Double) {
        guard !s.stable else {return}
        let input=axis(12,6),distanceToEnd=input<0 ? s.height:ropeTop-s.height
        let vmax=shift ? 7.8:2.7
        let desired=input*min(vmax,0.64+sqrt(14*max(0,distanceToEnd)))
        cableSpeed+=(desired-cableSpeed)*(1-exp(-(input==0 ? 13:8)*dt))
        if abs(cableSpeed)<0.012 {cableSpeed=0}
        s.height=clamp(s.height+cableSpeed*dt,0,ropeTop)
        if grounded || s.height>=ropeTop {cableSpeed=0}
        let free=ease(ropeTop-s.height,0,4)*ease(s.height,0,3)
        let limit=min(4,(ropeTop-s.height)*0.43)
        s.lateral=clamp(s.lateral+side*dt*2.15,-limit,limit)
        // Damped pendulum. A longer free span reacts more slowly to gusts.
        let frequency=sqrt(9.81/clamp(ropeTop-s.height,2,24))
        let gust=wind*(0.039*sin(s.elapsed*1.38)+0.029*cos(s.elapsed*0.62))
        impulse+=dt*(gust*free-frequency*frequency*swing-1.24*impulse)
        swing=clamp(swing+impulse*dt,-1.7*free,1.7*free)
        if s.height>=ropeTop && input>0 {
            s.mode = .passage;s.crossing=1;s.returning=true;s.pitch = -0.18;s.yaw=0;resetMotion();save()
        }
    }
    func moveHatch(_ dt:Double) {
        let v=axis(13,1)
        s.height=clamp(s.height+v*dt*1.95,farm.h,ropeTop)
        if s.height>=ropeTop && v>0 {
            s.mode = .roof;s.room=P(0,3.49);s.pitch = -0.25;s.yaw=pi
        } else if s.height<=farm.h && v<0 {
            s.mode = .top;s.room=hatchPoint;s.yaw=0;s.pitch = -0.1
        } else {return}
        keys.removeAll();save()
    }
}
func roofDeck(_ m:Mesh,_ f:Farm) {
    let o=xyz(f.p,f.h)
    func box(_ p:V,_ size:V,_ c:Int){m.box(o+p,size,c)}
    m.finish = .steel
    // Roof panels surround an actual opening above the ladder.
    box(V(0,2.49,-2.82),V(5.5,0.3,8.76),snow)
    box(V(0,2.49,4.26),V(5.5,0.3,1.88),snow)
    box(V(0,0,5.08),V(5.35,4.9,0.24),0xc9d8db)
    box(V(0,0,4.9),V(2.6,2.8,0.14),0x466478)
    for k in [-1.0,1.0] {
        box(V(k*1.82,2.49,2.44),V(1.86,0.3,1.76),snow)
        box(V(k*0.91,2.71,2.44),V(0.116,0.14,1.88),yellow)
        for z in [-6.83,-4.4,-1.85,0.35,2.78,4.96] {
            box(V(k*2.51,3.21,z),V(0.072,1.15,0.072),navy)
        }
        for y in [3.15,3.76] {
            box(V(k*2.51,y,-0.94),V(0.066,0.075,11.91),yellow)
            box(V(k*1.65,y,4.99),V(1.74,0.076,0.079),yellow)
            box(V(0,y,-6.84),V(5.06,0.073,0.077),yellow)
        }
        m.tube(o+V(k*0.41,-1.56,3.13),o+V(k*0.41,3.56,3.13),0.055,0.055,yellow,8)
        m.tube(o+V(k*0.74,2.68,1.65),o+V(k*0.74,3.42,1.65),0.036,0.036,teal,8)
        box(V(k*1.88,2.86,-2.89),V(1,0.43,3.64),navy)
        for i in 0..<18 {box(V(k*1.88,3.09,-4.5+Double(i)*0.19),V(0.89,0.032,0.11),0x98b1b8)}
    }
    for i in 0..<12 {box(V(0,-1.36+Double(i)*0.34,3.13),V(0.79,0.046,0.082),0x93abb4)}
    m.finish = .checker
    box(V(0,2.66,4.21),V(2.12,0.046,1.74),0x92a6ab)
    box(V(0,2.66,0.43),V(1.88,0.046,2.21),0x92a6ab)
    m.finish = .paint
    for i in 0..<10 {box(V(-0.818+Double(i)*0.18,2.703,5.01),V(0.18,0.03,0.24),i%2==0 ? yellow:ink)}
    box(V(0,0.78,4.79),V(1.94,0.53,0.13),teal)
    // An open, upright hatch cover and handle.
    box(V(-1.06,3.47,2.44),V(0.13,1.65,1.74),teal)
    box(V(-0.95,3.85,2.44),V(0.15,0.09,0.59),yellow)
    m.pole(f.p+P(1.98,-5.61),f.h+2.64,1.97,0.047,0.047,navy)
    m.finish = .glow
    m.pole(f.p+P(1.98,-5.61),f.h+4.61,0.16,0.14,0.14,red)
}
func roofRig()->Mesh {
    let m=Mesh()
    for i in 0...1 {
        let x=i==0 ? -0.66:0.66
        let a=V(x,0.02,4.64),b=V(x,2.18,4.64),c=V(x,2.18,10.96)
        m.tube(a,b,0.073,0.073,teal)
        m.tube(b,c,0.075,0.075,yellow)
        m.tube(a+V(0,0.54,0),b+V(0,0,1.25),0.052,0.052,teal)
        m.tube(c-V(0.075,0,0),c+V(0.075,0,0),0.135,0.135,navy)
        let color=i==0 ? yellow:red
        m.tube(V(-1.57,1.39,4.25),b,0.023,0.023,color,8)
        m.tube(b-V(0,0.097,0),c-V(0,0.097,0),0.022,0.022,color,8)
    }
    for i in 0..<7 {
        let a=V(-1.57,1.35+Double(i)*0.027,4.25)
        m.tube(a,a+V(0,0.023,0),0.2,0.2,i%2==0 ? yellow:red,18)
    }
    return m
}
let spans=14
extension World {
    func fullLines(_ g:Game,_ visible:Bool,_ hanging:Bool) {
        let f=g.farm,s=g.s
        for (i,node) in lines.enumerated() {
            node.isHidden = !visible
            if !visible {continue}
            let sign=i<spans ? -1.0:1.0,j=i%spans
            let a=xyz(f.p+P(sign*0.66,10.96),f.h+4.82)
            let attached=hanging && s.mode != .passage
            let y=attached ? g.ropeEye-0.64:g.ropeTop-0.64
            let b=xyz(f.p+P((attached ? g.offset:0)+sign*0.36,ropeZ-0.39),y)
            let c=xyz(f.p+P(sign*0.55,ropeZ),0.105)
            func point(_ k:Int)->V {
                if k==0 {return a}
                if k==spans {return c}
                let u=Double(k-1)/Double(spans-1)
                let flutter=sin(u*pi)*min(1,y/12)*sin(s.elapsed*1.4+u*6+sign*0.34)*g.wind
                return b+(c-b)*u+V(0.115*flutter,0,0.06*flutter)
            }
            let p=point(j),q=point(j+1),len=distance(p,q)
            if len<0.001 {node.isHidden=true;continue}
            let width=Float(clamp(min(distance(eye,p),distance(eye,q))*0.048,1,3.8))
            node.place(p);node.simdScale=SIMD3(width,Float(len),width)
            node.simdOrientation=simd_quatf(from:SIMD3(0,1,0),to:SIMD3<Float>(normalize(q-p)))
        }
    }
}
