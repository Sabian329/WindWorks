import SceneKit
import simd

struct Building {
    let center:P, half:P, floors:Int, wall:Int, roof:Int
    func contains(_ p:P,_ r:Double)->Bool {
        abs(center.x-p.x)<half.x+r && abs(center.y-p.y)<half.y+r
    }
}
let settlement:[Building] = {
    var homes=[Building](),r=RNG()
    for (x,z) in [(-37.0,265.0),(32,210),(-42,105),(39,16),(-40,-101),(53,-269),(-47,-382),(43,-551),(-63,-731),(60,392)] {
        for j in 0..<3 {
            let i=homes.count
            homes.append(Building(center:P(x+r.d(-4,4),z+Double(j)*24),half:P(r.d(6.6,9),r.d(4.5,7)),floors:1+(i%3==0 ? 1:0),wall:[0xffefd2,0xe49e71,0xc3ddce,0xe7d5b3,0xf3f1de][i%5],roof:[0xb44732,0x35485d,0x885147][i%3]))
        }
    }
    for i in -3...3 where i != 0 {
        for z in roads {
            homes.append(Building(center:P(Double(i)*78,z+31),half:P(13,8),floors:1,wall:0xbb5940,roof:0x3f5362))
        }
    }
    return homes
}()
func blocked(_ p:P,_ r:Double)->Bool {
    if p.x < -1 && p.x > -26 && p.y>310 && p.y<345 {
        if p.x > -21.5-r && p.x < -2.9+r && p.y > 316-r && p.y < 324.85+r {return true}
        if abs(p.x+21.4)<0.24+r && p.y<338+r && p.y>316-r {return true}
        if abs(p.y-338)<0.22+r && p.x > -21.5-r && p.x < -2.8+r {return true}
        if abs(p.x+3)<0.23+r && p.y > 333-r && p.y<338+r {return true}
        if p.x < -17.9+r && p.y>324 && p.y<337 {return true}
        if p.y>335.7-r && p.y<338 && p.x > -17-r && p.x < -6+r {return true}
    }
    return settlement.contains{$0.contains(p,r)}
}
extension Mesh {
    func oval(_ p:V,_ radii:V,_ col:Int,_ n:Int=9,_ rows:Int=5) {
        func at(_ u:Int,_ v:Int)->V {
            let a=Double(u)*2*pi/Double(n),b=Double(v)*pi/Double(rows)-pi/2
            return p+V(sin(a)*cos(b),sin(b),cos(a)*cos(b))*radii
        }
        for j in 0..<rows {for i in 0..<n {
            quad(at(i,j),at(i+1,j),at(i+1,j+1),at(i,j+1),col,0.87+Double(j)*0.042)
        }}
    }
    func letters(_ text:String,_ p:V,_ size:Double,_ c:Int) {
        let font:[Character:[Int]]=[
            "A":[2,5,7,5,5],"B":[6,5,6,5,6],"D":[6,5,5,5,6],"E":[7,4,6,4,7],"G":[7,4,5,5,7],
            "I":[7,2,2,2,7],"K":[5,5,6,5,5],"L":[4,4,4,4,7],"M":[5,7,7,5,5],"N":[5,7,7,7,5],
            "O":[7,5,5,5,7],"P":[6,5,6,4,4],"R":[6,5,6,5,5],"S":[7,4,7,1,7],"T":[7,2,2,2,2],
            "U":[5,5,5,5,7],"W":[5,5,7,7,5],"X":[5,5,2,5,5],"Y":[5,5,2,2,2],"Z":[7,1,2,4,7],"-":[0,0,7,0,0],
            "0":[7,5,5,5,7],"1":[2,6,2,2,7],"2":[7,1,7,4,7],"3":[7,1,7,1,7],"5":[7,4,7,1,7],"6":[7,4,7,5,7],"7":[7,1,2,2,2],"9":[7,5,7,1,7],"4":[5,5,7,1,1],"8":[7,5,7,5,7]]
        for (i,key) in text.enumerated() {
            guard let glyph=font[key] else {continue}
            for (j,bits) in glyph.enumerated() {for k in 0..<3 where bits & (4>>k) != 0 {
                let v=p+V(Double(4*i+k-2*text.count+1),Double(2-j),0)*size
                let a=V(size*0.51,0,0),b=V(0,size*0.51,0)
                quad(v-a-b,v+a-b,v+a+b,v-a+b,c)
            }}
        }
    }
}
func village(_ m:Mesh) {
    for b in settlement {
        let x=b.half.x,z=b.half.y,h=Double(b.floors)*3.25+0.65
        let p=xyz(b.center,0),roof=p+V(0,h,0)
        m.finish = .concrete
        m.box(p+V(0,h*0.5,0),V(2*x,h,2*z),b.wall)
        m.box(p+V(0,0.33,0),V(2*x+0.12,0.68,2*z+0.12),0x897e70)
        m.finish = .wood
        for sign in [-1.0,1.0] {
            let peak=roof+V(0,3.8,0),a=V(x+0.6,0,0),e=V(0,0,sign*(z+0.8))
            m.tri(roof-a+e,roof+a+e,peak+e,b.wall)
            m.quad(peak-e,roof+a*sign-e,roof+a*sign+e,peak+e,b.roof)
            m.tube(roof+a*sign-e,roof+a*sign+e,0.14,0.14,navy,6)
            m.box(p+V(0,1.4,z*sign),V(1.7,2.8,0.22),0x574735)
            for floor in 0..<b.floors {
                let y=Double(floor)*3.25+1.94
                func window(_ pt:V,_ side:Bool) {
                    let pane=side ? V(0.26,1.44,1.9):V(1.9,1.44,0.26)
                    m.finish = .paint
                    m.box(pt,pane+V(0.17,0.23,0.17),snow)
                    m.finish = .glass
                    m.box(pt,pane+(side ? V(0.25,0,0):V(0,0,0.25)),0x447185)
                    m.finish = .paint
                    m.box(pt,side ? V(0.55,1.47,0.09):V(0.09,1.47,0.55),snow)
                }
                for k in [-0.55,0.55] {window(p+V(k*x,y,sign*z),false)}
                for k in [-0.57,0.0,0.57] {window(p+V(sign*x,y,k*z),true)}
            }
        }
        m.finish = .concrete
        m.box(roof+V(x*0.48,2,-1.7),V(1.04,4.7,1.14),0xb96949)
        m.box(roof+V(x*0.48,4.36,-1.7),V(1.32,0.23,1.39),navy)
        let side=b.center.x>0 ? -1.0:1.0
        if abs(b.center.x)<60 {
            let stop=b.center.x+x*side
            m.tile(P((stop+side*(-5))*0.5,b.center.y),abs(stop)-5,3.3,0xc0ad8e,0.027)
        }
    }
}
func hall(_ m:Mesh) {
    m.finish = .steel
    m.box(V(-12.2,7.36,327),V(19.8,0.48,23),0x758993)
    m.box(V(-21.4,3.62,327),V(0.34,7.24,22),0xadbdc5)
    m.box(V(-12.2,3.62,338),V(18.8,7.24,0.4),0xdbe3e1)
    m.box(V(-3,3.62,335.5),V(0.38,7.24,5.1),0xa7b8b8)
    m.box(V(-3,6.52,327.5),V(0.42,1.3,11.3),teal)
    m.box(V(-12.3,6.14,323.84),V(18.5,2.1,0.25),0xc0caca)
    m.box(V(-19.48,2.68,320),V(3.9,5.4,8),0x9cadbe)
    for z in [324.5,329.4,333.1,337.4] {
        m.finish = .paint
        m.box(V(-12.2,6.76,z),V(18.75,0.44,0.21),navy)
        m.box(V(-12.2,6.51,z),V(18.85,0.08,0.44),0x456074)
        for x in [-20.95,-3.04] {
            if x < -10 || z != 329.4 {
                m.box(V(x,3.3,z),V(0.34,6.6,0.34),navy)
                for k in 0..<6 {m.box(V(x,0.16+Double(k)*0.29,z),V(0.38,0.26,0.38),k%2==0 ? yellow:ink)}
            }
            m.tube(V(x,5.1,z),V(x+(x < -10 ? 2:-2),6.8,z),0.105,0.105,navy,6)
        }
        for x in [-16.4,-9.6,-5.7] {
            m.box(V(x,5.99,z),V(2.84,0.18,0.55),navy)
            m.finish = .glow
            m.box(V(x,5.87,z),V(2.7,0.09,0.43),0xe4faff)
            m.finish = .paint
            for d in [-1.0,1.0] {m.pole(P(x+d,z),6,0.77,0.025,0.025,navy,5)}
        }
    }
    for i in 0..<6 {
        let x = -19.1+Double(i)*2.87
        m.finish = .glass
        m.box(V(x,5.2,337.71),V(2.6,2,0.14),0x79b9cb)
        m.finish = .paint
        m.box(V(x,5.2,337.6),V(0.08,2,0.1),navy)
    }
    for i in 0..<5 {
        let x = -15.85+Double(i)*2.07
        m.finish = .steel
        m.box(V(x,1.58,336.92),V(1.96,3.16,1.26),i%2==0 ? teal:0x456073)
        for y in [2.4,2.57,2.74] {m.box(V(x,y,336.25),V(1.36,0.06,0.07),navy)}
        m.box(V(x+0.65,1.63,336.24),V(0.08,0.46,0.11),yellow)
    }
    m.finish = .paint
    for y in [0.27,1.58,2.89,4.2] {
        m.box(V(-19.73,y,330.1),V(2.55,0.15,10.48),teal)
        for i in 0..<5 {
            let z=Double(i)*2.01+326
            m.finish = .wood
            m.box(V(-19.58,y+0.61,z),V(2.1,1.01,1.83),i%2==0 ? 0xb77f4b:0xd19c5d)
            m.finish = .paint
            m.box(V(-18.5,y+0.62,z),V(0.08,0.4,0.72),snow)
        }
    }
    for z in [325.1,330.1,335.1] {m.box(V(-18.29,2.48,z),V(0.19,4.96,0.21),yellow)}
    m.box(V(-12.4,3.43,324.17),V(5.6,0.93,0.19),navy)
    m.letters("WINDWORKS",V(-12.4,3.43,324.28),0.117,snow)
    m.box(V(-6.48,3.62,324.16),V(4.1,0.9,0.19),teal)
    m.letters("SPRZET",V(-6.48,3.62,324.28),0.114,yellow)
    for z in [325.38,333.1] {m.tile(P(-11.1,z),16,0.11,yellow,0.055)}
    for i in 0..<13 {m.tile(P(-2.51,325+Double(i)*0.61),0.68,0.32,yellow,0.056)}
    for x in [-16.92,-14.92,-9.33] {
        m.tube(V(x,1.05,324.26),V(x,2.88,324.26),0.045,0.045,navy)
    }
    for i in 0..<9 {
        let x = -11.94+Double(i)*0.078
        m.box(V(x,1.171,324.76),V(0.064,0.027,0.16),mist)
    }
    m.finish = .canvas
    for x in [-16.13,-9.96] {
        m.box(V(x,0.69,324.65),V(1.01,1.36,0.67),0x3e576e)
        for y in [0.27,0.63,0.99] {m.box(V(x,y,325),V(0.42,0.058,0.051),yellow)}
    }
}
func roadsideFences(_ m:Mesh) {

    m.finish = .wood
    for i in -12...6 {
        let z=Double(i)*51
        if roads.contains(where:{abs($0-z)<26}) || abs(z+180)<25 || z>277 {continue}
        let x=i%2==0 ? -10.0:10.0
        for j in 0...8 {
            let p=P(x,z+Double(j)*4)
            m.box(xyz(p,0.62),V(0.16,1.26,0.15),0x98603d)
        }
        for h in [0.54,0.99] {m.box(V(x,h,z+16),V(0.14,0.14,32),0xcd985e)}
    }
 }
func roadside(_ m:Mesh) {
    var rng=RNG()
    m.finish = .foliage
    for _ in 0..<7900 {
        let sign=rng.d(0,1)<0.5 ? -1.0:1.0
        let p=P(sign*rng.d(5.65,17.4),rng.d(-745,305))
        if road(p) {continue}
        let c=[0x92be48,0xb7d758,0x6da541,0x638d3f][Int(rng.d(0,4))]
        for _ in 0..<4 {
            let v=xyz(p+P(rng.d(-0.2,0.2),rng.d(-0.2,0.2)),0)
            let a=dir(rng.d(-pi,pi))*rng.d(0.04,0.115)
            m.tri(v-xyz(a,0),v+xyz(a,0),v+V(rng.d(-0.13,0.13),rng.d(0.16,0.53),0.07),c)
        }
        if rng.d(0,1)<0.077 {m.oval(xyz(p,0.35),V(0.09,0.063,0.09),sign>0 ? snow:yellow,5,2)}
    }
}
