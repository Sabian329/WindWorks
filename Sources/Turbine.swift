import SceneKit
import simd

func nacelle(_ m:Mesh, _ f:Farm) {
    let o=xyz(f.p,f.h)
    func box(_ p:V,_ size:V,_ c:Int){m.box(o+p,size,c)}
    m.finish = .steel
    for side in [-1.0,1.0] {
        box(V(side*2.7,0,-1),V(0.25,5.2,12.4),snow)
        box(V(side*2.86,1,-1),V(0.09,0.68,12.48),teal)
        box(V(side*2.08,0,5),V(1.34,4.87,0.26),snow)
        for z in [-5.0,-2.8,-1.0,1.8,4.0] {
            box(V(side*2.52,0,z),V(0.2,4.86,0.12),navy)
        }
        for i in 0..<8 {box(V(side*2.9,-0.43,-5.7+Double(i)*0.37),V(0.09,1.2,0.15),0x52667a)}
        box(V(side*1.98,-0.14,2.4),V(0.94,2.9,3.8),0x4c6676)
        for i in 0..<4 {
            box(V(side*1.48,0,1.18+Double(i)*0.83),V(0.1,2.32,0.75),0x2d4556)
            m.finish = .glow
            box(V(side*1.41,0.63,1.18+Double(i)*0.83),V(0.08,0.13,0.37),i==2 ? yellow:mint)
            m.finish = .steel
        }
        box(V(side*1.79,-1.68,-0.2),V(1.8,0.23,9.7),0x526975)
        for d in 0...2 {
            let a=V(side*(1.12+Double(d)*0.29),1.53,0)
            m.tube(o+a-V(0,0,6),o+a+V(0,0,4.7),0.099,0.099,[yellow,teal,red][d],8)
        }
    }
    roofDeck(m,f)
    box(V(0,0,-7.12),V(5.5,5,0.2),snow)
    box(V(0,-1.68,-4.04),V(5.4,0.23,6.1),0x526975)
    box(V(0,1.95,5),V(3.21,1.01,0.27),teal)

    m.finish = .checker
    box(V(0,-1.71,3.05),V(1.82,0.22,3.86),0xa4b9bf)
    m.finish = .paint
    for side in [-1.0,1.0] {
        for d in 0...2 {
            m.pole(f.p+P(side*1.89,0.2+Double(d)*0.16),0,f.h-1,0.065,0.065,[teal,navy,yellow][d],8)
        }
    }
    for z in [-3.6,0.1,4.27] {
        box(V(0,1.98,z),V(2.1,0.29,0.57),navy)
        m.finish = .glow
        box(V(0,1.82,z),V(1.95,0.05,0.44),0xe0ffff)
        m.finish = .paint
    }
    m.box(xyz(f.p+P(0,3.5),4.08),V(3.36,0.98,0.21),navy)
    m.letters(f.code,xyz(f.p+P(0,3.62),4.08),0.115,snow)
    for side in [-1.0,1.0] {
        m.box(xyz(f.p+P(1.25*side,3.7),1.76),V(0.14,3.55,0.24),yellow)
        m.box(xyz(f.p+P(side*0.69,3.91),1.51),V(0.08,0.48,0.08),navy)
    }
}
func machinery(_ m:Mesh,_ f:Farm) {
    let a=xyz(f.p,0),b=xyz(f.p,f.h)
    m.finish = .checker
    m.disk(f.p,3.28,0x89969b,0.108)
    m.finish = .steel
    let pt=xyz(f.p+consolePoint,0)
    m.box(pt+V(0,0.76,0),V(1.16,1.52,0.54),teal)
    m.box(pt+V(0,1.59,0),V(1.18,0.81,0.51),navy)
    m.box(pt+V(0,1.09,0.21),V(1.35,0.12,0.59),0x637787)
    m.finish = .glow
    m.box(pt+V(0,1.59,0.27),V(1.04,0.67,0.03),0x10495a)
    m.letters("STOP",pt+V(0,1.59,0.298),0.052,snow)
    m.finish = .paint
    m.pole(f.p+consolePoint+P(0,0.36),1.16,0.095,0.118,0.118,red,16)
    for i in 0...2 {m.box(pt+V(Double(i)*0.28-0.28,0.65,0.29),V(0.14,0.52,0.06),navy)}
    for k in [-1.0,1.0] {
        m.box(a+V(2.28*k,1.1,0),V(0.43,2.2,1.43),0x597789)
        m.box(a+V(2.06*k,1.65,0),V(0.1,0.33,1.1),yellow)
        for z in [-0.46,0.49] {m.pole(f.p+P(2.4*k,z),2,3.4,0.095,0.095,teal)}
    }
    // Gearbox and drive shaft on the service side of the nacelle.
    let center=b+V(-0.66,-0.23,-4.79)
    m.finish = .steel
    m.box(center+V(0,-1.05,0),V(2.61,0.52,3.35),navy)
    m.box(center,V(2.47,1.99,2.53),0x306277)
    m.tube(center-V(0,0,2.18),center+V(0,0,1.73),0.65,0.65,0x597789,20)
    m.finish = .paint
    for i in 0...9 {
        m.box(center+V(0,0,Double(i)*0.24-1.11),V(2.62,2.09,0.084),0x40798b)
    }
    for (z,r,c) in [(1.31,1.09,navy),(1.4,0.98,0x6a8f9c),(1.48,0.76,teal),(1.54,0.57,yellow),(1.71,0.32,navy)] {
        m.tube(center+V(0,0,z),center+V(0,0,z+0.12),r,r,c,28)
    }
    for i in 0..<18 {
        let v=center+V(sin(Double(i)*pi/9)*0.88,cos(Double(i)*pi/9)*0.88,1.51)
        m.tube(v,v+V(0,0,0.084),0.067,0.067,navy,6)
    }
    m.box(center+V(0,1.27,0.85),V(2.42,0.44,0.1),ink)
    m.letters("GEARBOX",center+V(0,1.27,0.92),0.062,yellow)
    // Trolley, hoist, hanging chain and hook.
    m.box(b+V(1.25,1.94,-2.36),V(0.39,0.24,7.36),yellow)
    m.box(b+V(1.25,1.44,-2.61),V(0.92,0.68,0.69),0xff9121)
    for x in [1.01,1.25,1.49] {m.box(b+V(x,1.46,-2.25),V(0.14,0.45,0.04),navy)}
    for k in [-1.0,1.0] {m.tube(b+V(1.25+0.14*k,1.18,-2.61),b+V(1.25+0.055*k,-0.06,-2.61),0.023,0.023,ink)}
    m.box(b+V(1.25,-0.12,-2.61),V(0.3,0.22,0.23),yellow)
    for i in 0..<13 {
        func hook(_ t:Double)->V {b+V(1.25+0.137*sin(t),-0.36+0.137*cos(t),-2.61)}
        m.tube(hook(Double(i)*0.36),hook(Double(i+1)*0.36),0.032,0.032,0xf5b831,8)
    }
    let station=b+xyz(stationPoint,2.65)
    m.box(station+V(0,0.59,0),V(0.49,1.18,0.49),teal)
    m.box(station+V(0,1.23,0),V(0.53,0.18,0.58),yellow)
    for k in [-1.0,1.0] {
        let pos=station+V(k*0.126,1.4,0)
        m.tube(pos-V(0,0,0.09),pos+V(0,0,0.09),0.112,0.112,navy)
    }
}

func workTool(_ index:Int)->Mesh {
    let m=Mesh()
    m.finish = .paint
    switch index {
    case 0:
        m.box(V(0,0,0.081),V(0.34,0.137,0.125),0xcb9045)
        for i in -5...5 {m.box(V(Double(i)*0.029,0,0),V(0.021,0.121,0.069),navy)}
    case 1:
        m.tube(V(0,0,0.014),V(0,0,0.072),0.204,0.204,0x506273,24)
        m.tube(V(0,0,0.07),V(0,0,0.188),0.142,0.094,yellow,18)
        m.tube(V(0,0,0.121),V(0.34,-0.16,0.26),0.083,0.062,teal)
    case 2:
        m.box(V(0,0,0.049),V(0.335,0.223,0.029),0xc7d7e2)
        m.box(V(0,0,0.084),V(0.26,0.058,0.081),yellow)
    default:
        m.finish = .canvas
        m.tube(V(-0.21,0,0.08),V(0.21,0,0.08),0.087,0.087,0xf9fcf8,20)
        m.tube(V(0.22,0,0.08),V(0.22,-0.15,0.16),0.017,0.017,navy)
    }
    m.finish = .rubber
    m.tube(V(0.08,-0.056,0.115),V(0.36,-0.31,0.41),0.035,0.058,navy)
    m.oval(V(0.32,-0.27,0.36),V(0.094,0.088,0.12),0x193044)
    m.tube(V(0.35,-0.29,0.41),V(1.02,-1.45,2.33),0.108,0.205,0xf89027)
    m.tube(V(0.35,-0.29,0.41),V(0.43,-0.43,0.633),0.121,0.127,navy)
    m.tube(V(0.44,-0.45,0.66),V(0.47,-0.51,0.77),0.13,0.136,0xe6f8cd)
    return m
}
func kitBucket()->Mesh {
    let m=Mesh()
    m.finish = .canvas
    m.tube(V(0,-0.36,0),.zero,0.189,0.221,yellow,20,false)
    m.tube(V(0,-0.036,0),V(0,0.014,0),0.228,0.228,navy,20,false)
    m.pole(.zero,-0.18,0.03,0.205,0.205,ink,18)
    for i in 0...3 {
        let p=P(Double(i)*0.07-0.111,0)
        m.pole(p,-0.153,0.2+Double(i)*0.061,0.034,0.034,[red,teal,navy,snow][i])
    }
    for k in [-1.0,1.0] {m.tube(V(k*0.205,-0.02,0),V(0,0.34,0),0.009,0.009,navy)}
    return m
}
