import SceneKit
import simd

let snow=0xf5f8ee, navy=0x143348, teal=0x087d82, yellow=0xffbe37, red=0xf35435
func color(_ hex:Int,_ alpha:CGFloat=1)->NSColor {
    NSColor(srgbRed:CGFloat((hex>>16)&255)/255,green:CGFloat((hex>>8)&255)/255,blue:CGFloat(hex&255)/255,alpha:alpha)
}
func rgba(_ hex:Int,_ brightness:Double=1)->SIMD4<Float> {
    let v=Float(brightness)/255
    return SIMD4(Float((hex>>16)&255)*v,Float((hex>>8)&255)*v,Float(hex&255)*v,1)
}
struct Vertex {var point:SIMD3<Float>;var tint:SIMD4<Float>
    var normal:SIMD3<Float>
    var tangent:SIMD4<Float>
    var uv:SIMD2<Float>
    var kind:Int
}
final class Mesh {
    var vertices=[Vertex]()
    var finish=Finish.paint
    func tri(_ a:V,_ b:V,_ c:V,_ col:Int,_ light:Double=1) {
        let normal=cross(b-a,c-a)
        if length_squared(normal)<1e-18 {return}
        let n=normalize(normal)
        let ref=abs(n.y)>0.8 ? V(0,0,-1):V(0,1,0)
        let u=normalize(cross(ref,n)),v=cross(n,u)
        let rgb=rgba(col,0.52+0.48*light)
        let tint=SIMD4<Float>(rgb.x*rgb.x,rgb.y*rgb.y,rgb.z*rgb.z,1)
        let kind=finish
        for p in [a,b,c] {
            let uv=P(dot(p,u),dot(p,v))/kind.repeatSize
            vertices.append(Vertex(point:SIMD3<Float>(p),tint:tint,normal:SIMD3<Float>(n),tangent:SIMD4(SIMD3<Float>(u),1),uv:SIMD2<Float>(uv),kind:kind.rawValue))
        }
    }
    func quad(_ a:V,_ b:V,_ c:V,_ d:V,_ col:Int,_ light:Double=1) {
        tri(a,b,c,col,light);tri(a,c,d,col,light)
    }
    func box(_ p:V,_ dim:V,_ col:Int) {
        let e=dim*0.5
        let a=p-e,b=p+e
        let x=V(dim.x,0,0),y=V(0,dim.y,0),z=V(0,0,dim.z)
        quad(a,a+y,a+x+y,a+x,col,0.82)
        quad(a+z,b-y,b,a+z+y,col,0.94)
        quad(a,a+z,a+z+y,a+y,col,0.75)
        quad(a+x,b-z,b,b-y,col,0.86)
        quad(a+y,b-x,b,b-z,col,1.05)
        quad(a,a+x,b-y,a+z,col,0.65)
    }
    func tile(_ p:P,_ w:Double,_ d:Double,_ col:Int,_ y:Double=0.02) {
        let a=xyz(p-P(w,d)*0.5,y),x=V(w,0,0),z=V(0,0,d)
        quad(a,a+z,a+x+z,a+x,col)
    }
    func tube(_ a:V,_ b:V,_ r:Double,_ end:Double,_ col:Int,_ n:Int=10,_ capped:Bool=true) {
        let axis=normalize(b-a)
        let x=normalize(cross(axis,abs(axis.y)>0.9 ? V(1,0,0):V(0,1,0))),z=cross(axis,x)
        var v=x
        for i in 1...n {
            let t=Double(i)*2*pi/Double(n),w=x*cos(t)+z*sin(t)
            let shade=0.86+0.16*dot((v+w)*0.5,V(0.82,0.22,0.53))
            quad(a+v*r,a+w*r,b+w*end,b+v*end,col,shade)
            if capped && r>0 {tri(a,a+w*r,a+v*r,col,0.82)}
            if capped && end>0 {tri(b,b+v*end,b+w*end,col)}
            v=w
        }
    }
    func pole(_ p:P,_ y:Double,_ h:Double,_ r:Double,_ end:Double,_ col:Int,_ n:Int=10) {
        tube(xyz(p,y),xyz(p,y+h),r,end,col,n)
    }
    func disk(_ p:P,_ rad:Double,_ col:Int,_ y:Double=0.044,_ stretch:Double=1) {
        var v=P(rad,0)
        for i in 1...22 {
            let a=Double(i)*2*pi/22,w=P(cos(a)*rad,sin(a)*rad*stretch)
            tri(xyz(p,y),xyz(p+w,y),xyz(p+v,y),col);v=w
        }
    }
    func node()->SCNNode {
        let stride=MemoryLayout<Vertex>.stride
        let data=vertices.withUnsafeBytes {Data($0)}
        func source(_ kind:SCNGeometrySource.Semantic,_ count:Int,_ offset:Int) -> SCNGeometrySource {
            SCNGeometrySource(data:data,semantic:kind,vectorCount:vertices.count,usesFloatComponents:true,componentsPerVector:count,bytesPerComponent:4,dataOffset:offset,dataStride:stride)
        }
        var batches=[[UInt32]](repeating:[],count:Finish.allCases.count)
        for (i,v) in vertices.enumerated() {batches[v.kind].append(UInt32(i))}
        let active=batches.indices.filter{!batches[$0].isEmpty}
        let elements=active.map{SCNGeometryElement(indices:batches[$0],primitiveType:.triangles)}
        let geo=SCNGeometry(sources:[source(.vertex,3,0),source(.color,4,16),source(.normal,3,32),
                                    source(.tangent,4,48),source(.texcoord,2,64)],elements:elements)
        geo.materials=active.map{surfaces[$0].material}
        return SCNNode(geometry:geo)
    }
}
func vanMesh(_ load:Int)->Mesh {
    let m=Mesh()
    m.disk(P(0,0),1.52,0x394751,0.071,2)
    m.box(V(0,0.69,0),V(2.15,0.7,5.1),navy)
    m.box(V(0,1.65,0.65),V(2.18,1.98,3.8),snow)
    m.finish = .glass
    m.box(V(0,1.62,-1.7),V(2.06,1.32,1.46),0x255169)
    m.finish = .paint
    m.box(V(0,2.38,-1.7),V(2.15,0.17,1.58),snow)
    m.box(V(0,1.05,-2.14),V(2.14,0.53,1.07),snow)
    m.box(V(0,0.95,-2.69),V(1.05,0.34,0.07),navy)
    m.box(V(0,1.13,0.01),V(2.22,0.51,5.13),teal)
    m.box(V(0,0.82,0.01),V(2.23,0.09,5.14),yellow)
    m.box(V(0,1.63,2.57),V(0.036,1.97,0.035),navy)
    m.box(V(0,0.56,2.58),V(0.78,0.23,0.12),yellow)
    for i in [-1.0,1.0] {
        m.finish = .glass
        m.box(V(i*0.52,1.94,2.58),V(0.9,0.72,0.06),0x41819c)
        m.finish = .paint
        m.box(V(i*0.97,1.05,2.61),V(0.19,0.54,0.055),red)
        m.box(V(i*0.81,1.07,-2.69),V(0.42,0.22,0.08),0xffedb5)
        m.box(V(i*1.17,1.85,-2.16),V(0.26,0.34,0.16),navy)
        m.box(V(i*1.06,1.79,-1.42),V(0.11,1.33,0.14),snow)
        m.box(V(i*0.69,2.77,0.5),V(0.08,0.12,3.95),navy)
        for z in [-1.65,1.62] {
            m.tube(V(i*0.84,0.48,z),V(i*1.15,0.48,z),0.45,0.45,0x1d2c37,16)
            m.tube(V(i*1.15,0.48,z),V(i*1.17,0.48,z),0.24,0.24,0xc1ced0,10)
        }
    }
    m.finish = .rubber
    m.box(V(0,0.43,2.68),V(2.23,0.16,0.22),0x1e3746)
    m.box(V(0,0.63,2.662),V(0.72,0.179,0.045),snow)
    m.letters("WW-014",V(0,0.63,2.695),0.023,ink)
    for k in [-1.0,1.0] {
        m.box(V(k*0.17,1.5,2.63),V(0.21,0.047,0.088),navy)
        m.box(V(k*0.99,0.92,2.654),V(0.16,0.094,0.036),snow)
        m.box(V(k*0.99,1.16,2.654),V(0.16,0.103,0.036),0xff8d22)
        m.box(V(k*0.77,2.48,2.61),V(0.28,0.08,0.09),navy)
        m.box(V(k*1.12,1.51,-0.87),V(0.065,0.088,0.28),navy)
        for z in [-1.65,1.62] {
            m.tube(V(k*1.17,0.48,z),V(k*1.19,0.48,z),0.108,0.108,navy,10)
        }
    }
    m.letters("WIND",V(-0.54,1.13,2.61),0.048,white)
    m.letters("WORKS",V(0.53,1.13,2.61),0.042,white)
    m.finish = .paint
    m.box(V(0,2.88,-1.26),V(1.55,0.13,0.21),yellow)
    for i in 0..<load {
        let z=Double(i)*0.77-0.64
        m.box(V(0,2.99,z),V(1.26,0.36,0.69),[yellow,teal,red,navy][i])
        for x in [-0.46,0.46] {m.box(V(x,3,z),V(0.063,0.39,0.7),navy)}
    }
    return m
}
func rotor(_ length:Double) -> Mesh {
    let m=Mesh()
    for i in 0...2 {
        let t=Double(i)*2*pi/3
        func pt(_ w:Double,_ d:Double,_ z:Double)->V {V(w*cos(t)+d*sin(t),w*sin(t)-d*cos(t),z)}
        let shape=bladeProfile(length)
        for j in 1..<shape.count {
            let (a,x)=shape[j-1], (b,y)=shape[j]
            let c=j==5 ? red:snow
            m.quad(pt(-x,a,0.42),pt(x,a,0.42),pt(y,b,0.42),pt(-y,b,0.42),c)
            m.quad(pt(-x,a,-0.42),pt(x,a,-0.42),pt(y,b,-0.42),pt(-y,b,-0.42),c,0.85)
            for k in [-1.0,1.0] {m.quad(pt(k*x,a,0.42),pt(k*x,a,-0.42),pt(k*y,b,-0.42),pt(k*y,b,0.42),c,0.76)}
        }
    }
    m.finish = .steel
    m.tube(V(0,0,-2.15),V(0,0,2.72),2.3,2.26,snow,32,false)
    m.finish = .paint
    m.tube(V(0,0,2.69),V(0,0,3.33),2.27,1.51,snow,32)
    m.tube(V(0,0,3.33),V(0,0,3.57),1.51,0.8,0xe8f2f0,32)
    m.tube(V(0,0,3.57),V(0,0,3.61),0.66,0.58,teal,24)
    for z in [-2.18,1.49,2.63] {
        m.tube(V(0,0,z),V(0,0,z+0.12),2.33,2.33,z<0 ? navy:teal,32,false)
    }
    return m
}
func base(_ m:Mesh) {
    m.finish = .concrete
    m.tile(P(-6.5,328.5),31,43,0xaab8b5,0.032)
    m.finish = .steel
    m.box(V(-10.5,2.6,319.9),V(15,5.2,8),0xdbe7de)
    m.finish = .paint
    m.box(V(-10.5,5.2,320.4),V(16.3,0.46,10.6),teal)
    m.box(V(-10.5,4.87,320.4),V(16,0.19,10.32),yellow)
    m.finish = .glass
    m.box(V(-13,2.1,323.93),V(8.9,3.81,0.13),0x4a869e)
    m.finish = .paint
    for x in [-17.2,-14.5,-11.8,-9.1] {m.box(V(x,2,324.02),V(0.1,4,0.15),navy)}
    m.box(V(-12,0.55,324.42),V(3.2,1.07,0.87),navy)
    m.finish = .wood
    m.box(V(-12,1.1,324.42),V(3.28,0.1,0.95),0xe8a762)
    m.finish = .paint
    m.box(V(-12,1.48,324.45),V(1.17,0.77,0.14),navy)
    m.finish = .glow
    m.box(V(-12,1.5,324.53),V(1.05,0.63,0.03),0x27dbba)
    for i in 0...2 {m.box(V(-12.13,1.34+0.13*Double(i),324.55),V(0.62,0.047,0.03),snow)}
    m.finish = .paint
    for x in [-8.35,-4.65] {m.box(V(x,1.5,324.24),V(0.11,3,0.8),navy)}
    for y in [0.23,1.14,2.05,2.98] {m.box(V(-6.5,y,324.25),V(3.8,0.11,0.86),teal)}
    for i in 0...4 {m.tile(P(-12+Double(i)*2.1,326),1.44,0.1,snow,0.05)}
    for x in [-1.94,1.94] {m.tile(P(x,319),0.13,7,snow,0.053)}
    for x in [-17.2,-9.1,-3.55] {
        m.box(V(x,4.27,324.27),V(0.73,0.2,0.36),navy)
        m.box(V(x,4.16,324.28),V(0.61,0.06,0.29),0xffedb5)
    }
    m.finish = .wood
    m.box(V(-12,1.13,324.74),V(0.8,0.05,0.22),0x1f3846)
    m.box(V(-13.08,1.37,324.48),V(0.47,0.48,0.28),teal)
    for i in 0..<3 {
        m.box(V(-13.23+Double(i)*0.15,1.6,324.47),V(0.12,0.16,0.21),[yellow,red,mist][i])
    }
    m.tube(V(-10.89,1.13,324.63),V(-10.89,1.38,324.63),0.087,0.1,yellow)
}
func shelfMesh(_ load:Int)->Mesh {
    let m=Mesh()
    for i in load..<4 {
        let x = -7.34+Double(i%2)*1.67,y=0.62+Double(i/2)*0.95
        m.box(V(x,y,324.3),V(1.27,0.55,0.7),[yellow,teal,red,navy][i])
        m.box(V(x,y+0.13,324.3),V(1.29,0.057,0.74),snow)
        m.box(V(x,y+0.05,324.69),V(0.26,0.12,0.04),navy)
    }
    return m
}
