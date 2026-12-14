import SceneKit
import simd

struct Worker {
    let name:String, a:P, b:P, coat:Int, tip:String
    func pose(_ time:Double)->(P,Double,Double) {
        let span=distance(a,b)
        let travel=span/1.26
        let cycle=travel+3
        let t=time.truncatingRemainder(dividingBy:cycle*2)
        let phase=t.truncatingRemainder(dividingBy:cycle)
        let f=t<cycle
        let p=(f ? a:b)+(f ? b-a:a-b)*min(1,phase/travel)
        let yaw=angle(f ? b-a:a-b)+pi*ease(phase,travel+2,travel+3)
        return (p,yaw,phase<travel ? sin(phase*6.2):0)
    }
}
let crew=[
    Worker(name:"Ola",a:P(-15.53,326.3),b:P(-15.53,334.85),coat:0xff9a26,tip:"Ola  •  Zlecenia znajdziesz na komputerze."),
    Worker(name:"Marek",a:P(-7,334.6),b:P(-12.4,334.6),coat:0x28999d,tip:"Marek  •  Odłóż sprzęt przy tylnych drzwiach."),
    Worker(name:"Iga",a:P(7.5,317),b:P(7.5,344),coat:0xf47831,tip:"Iga  •  M otwiera mapę całej okolicy."),
    Worker(name:"Jan",a:P(11,190),b:P(20,190),coat:0x419294,tip:"Jan  •  Farma jest na północ od bazy."),
    Worker(name:"Ewa",a:P(-11,114),b:P(-23,114),coat:0x43738a,tip:"Ewa  •  Na zakrętach warto zwolnić.")
]+farms.enumerated().map {i,f in
    Worker(name:["Piotr","Ala","Kamil"][i],a:f.p+P(6,-6),b:f.p+P(6,7),coat:0xf78325,tip:"Serwis  •  Winda jest przy wejściu do wieży.")
}
func ease(_ v:Double,_ a:Double,_ b:Double)->Double {
    let t=clamp((v-a)/(b-a),0,1)
    return t*t*(3-2*t)
}

final class Technician {
    let root=SCNNode()
    var arms=[SCNNode](),legs=[SCNNode](),forearms=[SCNNode](),shins=[SCNNode]()
    let torso:SCNNode
    init(_ world:World,_ coat:Int,_ player:Bool) {
        let m=Mesh()
        let orange=player ? yellow:snow
        m.finish = .canvas
        m.oval(V(0,0.05,0),V(0.236,0.217,0.173),navy)
        m.tube(V(0,0.11,0),V(0,0.55,0),0.212,0.268,coat,12)
        m.oval(V(0,0.52,0),V(0.284,0.119,0.191),coat)
        m.tube(V(0,0.237,0),V(0,0.294,0),0.234,0.241,0xdafb8c,12)
        m.tube(V(0,0.084,0),V(0,0.158,0),0.235,0.23,ink,12)
        m.box(V(0,0.33,0.22),V(0.338,0.411,0.15),navy)
        m.box(V(0,0.36,0.302),V(0.264,0.22,0.052),teal)
        m.box(V(0,0.36,0.336),V(0.2,0.038,0.026),yellow)
        for k in [-1.0,1.0] {
            for z in [-0.16,0.16] {m.tube(V(k*0.188,0.605,z),V(k*0.084,0.126,z),0.034,0.04,ink,6)}
            m.box(V(k*0.23,0.064,0.04),V(0.105,0.19,0.175),teal)
            m.box(V(k*0.23,0.121,0.04),V(0.114,0.058,0.18),yellow)
        }
        m.finish = .paint
        m.oval(V(0,0.73,-0.02),V(0.149,0.195,0.156),0xac6f4f,12)
        m.oval(V(0,0.79,0.023),V(0.158,0.18,0.148),0x43332a)
        m.oval(V(0,0.86,0),V(0.191,0.137,0.194),orange,14)
        m.oval(V(0,0.823,-0.037),V(0.204,0.038,0.225),orange,14)
        m.box(V(0,0.857,-0.192),V(0.108,0.072,0.05),navy)
        m.box(V(0,0.856,-0.22),V(0.079,0.048,0.014),snow)
        m.oval(V(0,0.759,-0.122),V(0.146,0.054,0.076),0x174358)
        for k in [-1.0,1.0] {m.oval(V(k*0.164,0.744,0),V(0.046,0.077,0.068),navy)}
        torso=world.add(m);root.addChildNode(torso)
        world.scene.rootNode.addChildNode(root)
        for k in [-1.0,1.0] {
            func bone(_ r:Double,_ length:Double,_ c:Int,_ parent:SCNNode,_ p:V,_ end:Int)->SCNNode {
                let b=Mesh()
                b.finish = .canvas
                b.tube(.zero,V(0,-length,0),r,r*0.82,c,9)
                b.oval(.zero,V(repeating:r),c,8,4)
                if end==1 {b.oval(V(0,-length,0),V(0.072,0.101,0.073),ink,8,4)}
                if end==2 {
                    b.finish = .rubber
                    b.box(V(0,-length,-0.05),V(0.193,0.14,0.308),ink)
                    b.box(V(0,-length+0.07,-0.06),V(0.188,0.033,0.24),0x675243)
                }
                if end>0 {b.tube(V(0,-0.146,0),V(0,-0.196,0),r,r,0xdef48f,9)}
                let node=world.add(b);node.place(p);parent.addChildNode(node)
                return node
            }
            let leg=bone(0.124,0.404,0x28445c,root,V(k*0.127,0,0),0)
            legs.append(leg);shins.append(bone(0.102,0.392,navy,leg,V(0,-0.404,0),2))
            let arm=bone(0.098,0.315,coat,torso,V(k*0.283,0.49,0),0)
            arms.append(arm);forearms.append(bone(0.081,0.29,coat,arm,V(0,-0.315,0),1))
        }
    }
    func pose(_ feet:V,_ yaw:Double,_ step:Double,_ seated:Double=0,_ carry:Bool=false,_ climb:Bool=false) {
        root.place(feet+V(0,0.87+abs(step)*0.043-seated*0.08,0))
        root.rotate(0,yaw)
        torso.rotate(seated*0.28-abs(step)*0.06,0,step*0.049)
        for i in 0...1 {
            let k=i==0 ? -1.0:1.0,a=step*k
            legs[i].rotate(0.13+a*0.63+seated*1.12+(climb ? 0.45:0),0,k*(0.05+seated*0.29))
            shins[i].rotate(-0.15-abs(a)*0.44-seated*0.66-(climb ? 0.64:0),0)
            arms[i].rotate(carry ? 0.55:(climb ? 2+a*0.54:-0.12-a*0.57+seated*(i==0 ? 1.96:0.65)),0,k*0.09)
            forearms[i].rotate(carry ? 1.21:(climb ? 0.39:0.32+seated*0.65),0)
        }
    }
}
