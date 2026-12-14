import SceneKit
import simd

extension SCNNode {
    func place(_ p:V) {simdPosition=SIMD3<Float>(p)}
    func rotate(_ pitch:Double,_ yaw:Double,_ roll:Double=0){simdEulerAngles=SIMD3(Float(pitch),Float(-yaw),Float(roll))}
}
func landscape()->Mesh {
    let m=Mesh()
    var r=RNG()
    m.finish = .grass
    m.tile(.zero,4200,4200,0x88ba6c,-0.05)
    let colors=[0x86bd63,0xa9cb61,0xe5c25e,0x83b95b,0x9aca65,0x73ac69,0xb7d464]
    for i in -10..<10 {for j in -10..<10 {
        let p=P(Double(i)*100+50,Double(j)*100+50),c=colors[Int(r.d(0,7))]
        m.tile(p,99,99,c,0)
        if c==0xe5c25e || i%3==0 {
            for k in -7...7 {m.tile(p+P(Double(k)*6.5,0),1.25,98,c==0xe5c25e ? 0xf2d074:0x9cc75b,0.008)}
        }
        if c==0xe5c25e {
            for _ in 0...4 {
                let t=p+P(r.d(-43,43),r.d(-43,43))
                if !road(t) {m.tube(xyz(t,0.68),xyz(t+P(1.4,0),0.68),0.69,0.69,0xd19340)}
            }
        }
    }}
    m.finish = .asphalt
    m.tile(.zero,11,2000,0xd1bb93,0.012)
    m.tile(.zero,9.6,2000,0x53626a,0.019)
    m.finish = .paint
    for x in [-4.35,4.35] {m.tile(P(x,0),0.13,2000,snow,0.023)}
    for j in -99...99 {
        let y=Double(j)*10
        m.tile(P(0,y),0.14,4,0xffedbe,0.023)
        if j%4==0 && !roads.contains(where:{abs($0-y)<10}) && abs(y-320)>35 {
            for x in [-5.7,5.7] {
                m.box(V(x,0.5,y),V(0.16,1,0.16),snow)
                m.box(V(x,0.83,y),V(0.17,0.21,0.17),red)
            }
        }
    }
    for y in roads {
        m.finish = .asphalt
        m.tile(P(0,y),680,10,0x53626a,0.029)
        m.finish = .paint
        for i in -33...33 {m.tile(P(Double(i)*10,y),4,0.14,snow,0.033)}
    }
    for layer in 0..<3 {
        let tones=[0x487864,0x648ea0,0x839bb0]
        let radius=Double(1200+layer*243)
        func ridge(_ index:Int,_ row:Int)->V {
            let a=Double(index%220)*2*pi/220
            let wave=sin(a*13+Double(layer))*0.25+cos(a*7)*0.18+0.12*sin(a*37)
            let h=(1+wave)*Double(96+layer*138)
            let dist=radius+Double(row)*97+34*cos(a*26)
            let heights=[-9.0,h*0.52,h,h*0.88,-9.0]
            return xyz(dir(a)*dist,heights[row])
        }
        for i in 0..<220 {for row in 0..<4 {
            let a=ridge(i,row),b=ridge(i+1,row)
            let c=ridge(i+1,row+1),d=ridge(i,row+1)
            m.tri(a,b,c,tones[layer],0.89+0.06*Double(row))
            m.tri(a,c,d,tones[layer])
        }}
    }
    for t in trees {
        let h=r.d(4.8,13)
        m.disk(t+P(-0.54,0.2),h*0.26,0x699653,0.016,0.78)
        m.finish = .bark
        m.pole(t,0,h*0.36,0.34,0.25,0x885b3a,5)
        m.finish = .foliage
        if t.x.truncatingRemainder(dividingBy:3)>0 {
            m.oval(xyz(t,h*0.57),V(h*0.29,h*0.35,h*0.31),0x508a42,7,4)
            m.oval(xyz(t+P(0.67,0.2),h*0.75),V(h*0.21,h*0.27,h*0.22),0x81b54c,7,4)
            continue
        }
        m.pole(t,h*0.18,h*0.6,h*0.24,0.19,0x246e59,7)
        m.pole(t,h*0.45,h*0.55,h*0.18,0.04,0x40945d,7)
    }
    m.finish = .sky
    for _ in 0..<65 {
        let p=P(r.d(-1380,1380),r.d(-1380,1380)), h=r.d(240,390)
        for _ in 0...4 {
            let q=p+P(r.d(-70,70),r.d(-42,42)),w=r.d(32,70)
            m.oval(xyz(q,h),V(w*1.44,w*0.53,w*1.1),0xfaffff,10,6)
        }
    }
    for f in farms {
        let p=f.p
        m.finish = .concrete
        m.disk(p,15,0xcac5ad,0.039)
        m.disk(p,6,0xa4b4b1,0.045)
        m.finish = .paint
        m.tube(xyz(p,0),xyz(p,1.3),3.8,3.8,teal,26,false)
        m.tube(xyz(p,1.3),xyz(p,f.h-1.8),3.35,1.98,snow,32,false)
        m.tube(xyz(p,1.33),xyz(p,1.64),3.39,3.39,yellow,28,false)
        m.box(xyz(p+P(0,3.54),1.6),V(2.15,3.2,0.42),navy)
        m.box(xyz(p+P(0,3.79),1.55),V(1.81,3.1,0.12),teal)
        m.box(xyz(p+P(0,3.89),2.85),V(1.96,0.21,0.12),yellow)
        nacelle(m,f);machinery(m,f)
        m.pole(p+P(0,-4),f.h+3,1.2,0.14,0.14,red)
        for i in 0..<34 {
            let y=Double(i)*5
            if y>f.h-4 {break}
            m.tube(xyz(p,y),xyz(p,y+0.12),3.46-y/f.h*1.35,3.46-y/f.h*1.35,0xc3d1d1,24,false)
        }
        for y in stride(from:5.0,to:f.h-3,by:6) {
            for x in [-1.14,1.14] {
                m.box(xyz(p+P(x,1.4),y),V(0.18,2.1,0.22),navy)
                m.box(xyz(p+P(x,1.27),y),V(0.13,1.97,0.08),0xfff1a4)
            }
        }
        m.finish = .steel
        for sign in [-1.0,1.0] {
            for j in 0...2 {
                let x=sign*(0.78+Double(j)*0.109)
                m.tube(xyz(p+P(x,-2.61),3.12),xyz(p+P(x,-1.47),f.h-1.86),0.047,0.047,[teal,navy,yellow][j],8)
            }
        }
        m.finish = .paint
        for y in stride(from:4.0,to:f.h-3,by:2) {
            let r=3.35-1.37*y/f.h
            m.box(xyz(p+P(0,-r+0.12),y),V(0.82,0.49,0.13),navy)
            m.letters(String(Int(y))+"M",xyz(p+P(0,-r+0.196),y),0.046,yellow)
        }
        for y in stride(from:6.0,to:f.h-3,by:4) {
            let r=3.35-1.37*y/f.h
            m.tube(xyz(p,y),xyz(p,y+0.12),r-0.09,r-0.09,0x8298a7,26,false)
            for x in [-0.7,0.7] {
                m.box(xyz(p+P(x,-r+0.36),y),V(0.13,0.55,0.28),navy)
                m.finish = .glow
                m.box(xyz(p+P(x,-r+0.51),y),V(0.08,0.45,0.05),0xfff0a3)
                m.finish = .paint
            }
        }
        for x in [-0.46,0.46] {m.box(xyz(p+P(x,1.25),f.h/2-0.84),V(0.12,f.h-1.68,0.12),yellow)}
        for i in 0..<Int((f.h-1.76)*2.5) {m.box(xyz(p+P(0,1.25),Double(i)*0.4),V(0.89,0.06,0.09),snow)}
    }
    base(m);hall(m);village(m);roadsideFences(m)
    return m
}
func skyImage(_ t:Double)->CGImage {
    let rgb=CGColorSpaceCreateDeviceRGB()
    let ctx=CGContext(data:nil,width:8,height:512,bitsPerComponent:8,bytesPerRow:32,space:rgb,bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue)!
    let a=color(0x429dd7).blended(withFraction:t,of:color(0x6259a1))!
    let b=color(0xd8f7ff).blended(withFraction:t,of:color(0xffb276))!
    let gradient=CGGradient(colorsSpace:rgb,colors:[b.cgColor,a.cgColor] as CFArray,locations:nil)!
    ctx.drawLinearGradient(gradient,start:.zero,end:CGPoint(x:0,y:512),options:[])
    return ctx.makeImage()!
}
final class World {
    let scene=SCNScene(),camera=SCNNode()
    var rotors=[SCNNode](),van=SCNNode(),parcel=SCNNode(),platform=SCNNode()
    var shelf=SCNNode(),shelfLoad = -1
    var load = -1, sky = -1, eye=V.zero, pitch=0.0, yaw=0.0
    var railings=SCNNode(),runner=SCNNode()
    var player:Technician!,actors=[Technician]()
    var taskLight=SCNNode(),chips=[[SCNNode]](),lines=[SCNNode]()
    var bucket=SCNNode(),attachments=[SCNNode](),disc=SCNNode(),sparks=SCNNode(),roller=SCNNode(),stationKit=SCNNode()
    var sunNode=SCNNode(),grassNode=SCNNode(),lastQuality:Graphics?
    var instruments=[SCNNode](),laser=SCNNode(),laserPoint=SCNNode()
    var paintNodes=[Int:SCNNode](),lastTraceRevision = -1
    var preview=false
    var meshes=[(SCNNode,Mesh)]()
    init(preview:Bool=false) {
        self.preview=preview
        camera.camera=SCNCamera()
        camera.camera?.zNear=0.06;camera.camera?.zFar=2700;camera.camera?.fieldOfView=64
        camera.camera?.projectionDirection = .vertical
        scene.rootNode.addChildNode(camera)
        scene.fogStartDistance=180;scene.fogEndDistance=1720;scene.fogColor=color(0xc9edf2)
        _=add(landscape())
        let grass=Mesh()
        roadside(grass);grassNode=add(grass)
        for f in farms {
            let n=add(rotor(f.h*0.47));n.place(xyz(f.p+P(0,7.3),f.h));rotors.append(n)
        }
        lighting();setupService()
        let bag=Mesh()
        bag.box(V(0,0,0),V(0.55,0.33,0.36),yellow);bag.box(V(0,0.05,0),V(0.56,0.04,0.37),navy)
        for x in [-0.15,0.15] {bag.box(V(x,0,0),V(0.05,0.35,0.37),teal)}
        parcel=add(bag);camera.addChildNode(parcel);parcel.place(V(0.32,-0.39,-0.69))
        let plat=Mesh()
        plat.finish = .checker
        plat.box(V(0,-1.7,0),V(2.8,0.2,2.4),0x637886)
        plat.finish = .paint
        platform=add(plat)
        let cage=Mesh()
        for x in [-1.25,1.25] {
            cage.box(V(x,0,0),V(0.11,4,0.1),yellow)
            cage.box(V(x,-0.43,0),V(0.09,0.12,2.4),yellow)
        }
        for sign in [-1.0,1.0] {
            cage.box(V(1.02*sign,-0.27,-0.96),V(0.071,2.77,0.085),navy)
            cage.box(V(1.02*sign,-0.71,-0.96),V(0.075,0.55,0.088),yellow)
        }
        for y in [-1.08,-0.79,0.88] {cage.box(V(0,y,-0.97),V(2.13,0.057,0.066),yellow)}
        for i in -8...8 {cage.box(V(Double(i)*0.12,-1.34,-0.98),V(0.012,0.62,0.028),navy)}
        cage.box(V(0.76,-0.1,-0.91),V(0.31,0.69,0.17),navy)
        cage.finish = .glow
        for y in [0.06,-0.24] {cage.tube(V(0.76,y,-0.818),V(0.76,y,-0.795),0.093,0.093,y>0 ? mint:yellow,14)}
        railings=add(cage)
    }
    func add(_ m:Mesh)->SCNNode {
        let n=preview ? SCNNode():m.node()
        scene.rootNode.addChildNode(n)
        if preview {meshes.append((n,m))}
        return n
    }
    func update(_ g:Game) {
        let s=g.s
        let sunset=Int((1-cos(s.elapsed*2*pi/900))*8)
        if sky != sunset && !preview {sky=sunset;scene.background.contents=skyImage(Double(sky)/16)}
        if load != s.load {
            van.removeFromParentNode();load=s.load;van=add(vanMesh(load))
        }
        let n=s.load+(s.hand ? 1:0)
        if shelfLoad != n {
            shelf.removeFromParentNode();shelfLoad=n
            if n<4 {shelf=add(shelfMesh(n))}
        }
        configure(g.graphics)
        let intro=g.titleScreen
        for (i,n) in rotors.enumerated() {
            var angle=(intro ? g.clock:s.elapsed)*0.42+Double(i)+0.26
            if !intro && i==s.job && s.outside {
                let start=s.rotorStart ?? 0
                let end=ceil(start/(2*pi))*(2*pi)
                angle=start+(end-start)*ease(s.elapsed-(s.stopTime ?? -10),0,2.5)
            }
            n.rotate(0,0,angle)
        }
        van.place(xyz(s.van,0));van.rotate(0,s.heading)
        van.isHidden=s.mode == .drive && g.cabin
        bodyAndCamera(g)
        worksite(g)
    }
    func project(_ point:V,_ size:NSSize)->(P,Bool) {
        let v=point-eye
        let off=P(v.x,v.z), forward=dot(off,dir(yaw)),z=forward*cos(pitch)+v.y*sin(pitch)
        let scale=size.height*0.5/tan(32*pi/180)/max(z,0.01)
        return (P(size.width/2+dot(off,right(yaw))*scale,size.height/2-(v.y*cos(pitch)-forward*sin(pitch))*scale),z>0.02)
    }
}
