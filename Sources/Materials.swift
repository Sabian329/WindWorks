import SceneKit
import simd

let sunlight=normalize(V(0.74,1,0.55))

enum Finish:Int,CaseIterable {
    case paint, asphalt, grass, concrete, steel, wood, glass, canvas, bark, foliage, glow, sky, checker, rubber
    var repeatSize:Double {
        switch self {
        case .grass: return 7
        case .asphalt: return 4.8
        case .concrete: return 3
        case .wood,.bark: return 1.15
        case .canvas,.rubber: return 0.39
        case .glass: return 6
        case .steel: return 1.8
        case .checker: return 0.65
        default: return 3.4
        }
    }
    var unlit:Bool {self == .sky || self == .glow}
    var shine:Double {
        switch self {
        case .glass:return 0.64
        case .steel:return 0.29
        case .paint,.checker:return 0.13
        default:return 0
        }
    }
}

// Periodic value noise keeps the margins of the repeating maps continuous.
private func noise(_ x:Double,_ y:Double,_ nx:Int,_ ny:Int)->Double {
    let a=x*Double(nx),b=y*Double(ny)
    let i=Int(a),j=Int(b)
    func value(_ u:Int,_ v:Int)->Double {
        var h=UInt32((u%nx)*32833+(v%ny)*18541+71)
        h = (h ^ (h>>16)) &* 0x7feb352d
        h = (h ^ (h>>15)) &* 0x846ca68b
        return Double((h ^ (h>>16))&65535)/65535-0.5
    }
    let f=a-Double(i),g=b-Double(j),s=f*f*(3-2*f),t=g*g*(3-2*g)
    return (value(i,j)*(1-s)+value(i+1,j)*s)*(1-t)+(value(i,j+1)*(1-s)+value(i+1,j+1)*s)*t
}
final class Surface {
    let size=256
    var pixels=[UInt8]()
    let material=SCNMaterial()
    init(_ finish:Finish) {
        let m=material
        m.isDoubleSided=true
        m.lightingModel = finish.unlit ? .constant:(finish.shine>0 ? .blinn:.lambert)
        m.locksAmbientWithDiffuse=true
        if finish.unlit {m.locksAmbientWithDiffuse=false;m.ambient.contents=NSColor.black;m.diffuse.contents=NSColor.white;return}
        let n=size
        var heights=[Double](repeating:0,count:n*n),rng=RNG()
        pixels.reserveCapacity(n*n*4)
        for j in 0..<n {for i in 0..<n {
            let x=Double(i)/Double(n),y=Double(j)/Double(n)
            let fine=rng.d(-0.5,0.5),blot=noise(x,y,5,5),mid=noise(x,y,24,24)
            var k=0.95,h=0.0,tone=0.0
            switch finish {
            case .paint:
                k=0.976+fine*0.036+mid*0.025+blot*0.04
                h=fine*0.013
            case .asphalt:
                k=0.84+blot*0.15+mid*0.17+fine*0.31
                if fine>0.42 {k+=0.18}
                if i<32 || i>222 {k-=0.074}
                h=fine*0.36+mid*0.1
            case .grass:
                let grain=noise(x,y,94,46)
                k=0.89+0.28*blot+0.21*mid+0.19*grain+fine*0.11
                tone=blot*0.23+grain*0.15
                h=grain*0.41+fine*0.32
            case .concrete:
                k=0.91+blot*0.1+mid*0.1+fine*0.12
                if i<2 || j<2 {k-=0.22;h = -0.5}
                else if i==2 || j==2 {k=1}
                h+=fine*0.09
            case .steel:
                k=0.93+noise(x,y,4,125)*0.09+mid*0.04+fine*0.03
                let u=i%128,v=j%128
                if u<2 || v<2 {k-=0.18;h = -0.31}
                let d=hypot(Double(min(u,128-u)),Double(min(v,128-v)))
                if d>9 && d<13 {k-=0.21;h = -0.2}
                else if d<9 {k+=0.05;h=0.08}
            case .wood,.bark:
                let bark=finish == .bark
                let stripe=bark ? noise(x,y,72,5):noise(x,y,4,74)
                k=0.87+stripe*0.3+mid*0.08+blot*0.16
                if (bark ? i:j)%64<2 {k-=0.16}
                h=stripe*(bark ? 0.8:0.21)
            case .glass:
                let band=(i+j/2)%168
                k=0.8+0.16*cos(y*2*pi)+blot*0.12
                if band<26 || (band>33 && band<39) {k+=0.2}
                tone = -0.15
            case .canvas,.rubber:
                k=0.92+fine*0.1+Double((i+j)%5)*0.014
                h=Double((i+j)%5)*0.03
            case .foliage:k=0.94+mid*0.11+blot*0.18
            case .checker:
                let u=i%32,v=j%32
                let a=((i/32+j/32)%2==0) ? v:u,b=(a==v ? u:v)
                let raised=abs(a-16)<4 && abs(b-16)<12
                k=raised ? 1:0.75+fine*0.1;h=raised ? 0.55:0
            default:break
            }
            for c in [k+tone,k,k-tone] {pixels.append(UInt8(clamping:Int(c*255)))}
            pixels.append(255);heights[j*n+i]=h
        }}
        func apply(_ data:[UInt8],_ property:SCNMaterialProperty,_ space:CGColorSpace) {
            let provider=CGDataProvider(data:Data(data) as CFData)!
            property.contents=CGImage(width:n,height:n,bitsPerComponent:8,bitsPerPixel:32,bytesPerRow:n*4,space:space,bitmapInfo:CGBitmapInfo(rawValue:CGImageAlphaInfo.noneSkipLast.rawValue),provider:provider,decode:nil,shouldInterpolate:true,intent:.defaultIntent)!
            property.wrapS = .repeat;property.wrapT = .repeat
            property.mipFilter = .linear;property.minificationFilter = .linear
            property.maxAnisotropy=8
        }
        apply(pixels,m.diffuse,CGColorSpace(name:CGColorSpace.sRGB)!)
        if finish.shine>0 {
            m.specular.contents=NSColor(white:finish.shine,alpha:1)
            m.shininess=finish == .glass ? 0.64:0.23
        }
        if finish != .glass && finish != .foliage {
            var normals=[UInt8]()
            normals.reserveCapacity(n*n*4)
            for j in 0..<n {for i in 0..<n {
                let dx=heights[j*n+(i+n-1)%n]-heights[j*n+(i+1)%n]
                let dy=heights[((j+n-1)%n)*n+i]-heights[((j+1)%n)*n+i]
                let v=normalize(V(dx,dy,1))
                for c in [v.x,v.y,v.z,1] {normals.append(UInt8((c+1)*127.5))}
            }}
            apply(normals,m.normal,CGColorSpace(name:CGColorSpace.linearSRGB)!)
        }
    }
}
let surfaces=Finish.allCases.map { Surface($0) }
