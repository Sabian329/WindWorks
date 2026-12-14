import AppKit

// Silhouettes for the inventory at the same scale as the row labels.
func gearSymbol(_ id:Int,_ p:P,_ accent:Int) {
    func line(_ a:Double,_ b:Double,_ c:Double,_ d:Double,_ width:Double=2.2,_ col:Int=mist) {
        segment(p+P(a,b),p+P(c,d),col,width)
    }
    func ring(_ q:P,_ x:Double,_ y:Double,_ col:Int) {
        let path=NSBezierPath(ovalIn:NSRect(x:p.x+q.x-x,y:p.y+q.y-y,width:x*2,height:y*2))
        path.lineWidth=2;color(col).setStroke();path.stroke()
    }
    switch id {
    case 0:
        for i in [-1.0,1.0] {
            line(i*9,-11,i*2,0,3,accent)
            line(i*9,-11,i*10,3)
            ring(P(i*5,7),4,3,mist)
        }
        line(-10,1,10,1,4,accent);dotAt(p,3,white)
    case 1:
        line(-4,6,2,-6,9,accent);dotAt(p+P(2,-6),6,accent)
        dotAt(p+P(2,-6),3,ink);ring(P(-4,7),3,3,white)
        line(1,-2,10,9,3.8,white)
    case 2:
        ring(P(2,2),6,9,accent)
        line(-5,-10,-5,9,4,accent);line(-5,-10,6,-10,4,accent)
        line(8,0,8,7,3.5,white)
    case 3:
        for i in -1...1 {ring(P(Double(i)*4,0),6,10,accent)}
        line(-10,-2,10,-2,2);line(-10,2,10,2,2)
    case 4:
        line(-10,-6,0,10,2.4,accent);line(9,-6,0,10,2.4,accent)
        for k in [-1.0,1.0] {ring(P(k*9,-7),2.6,4,white)}
        ring(P(0,8),3,3,white)
    default:
        dotAt(p,10,accent);paint(p.x-11,p.y+3,22,10,0x18394a)
        line(-12,3,12,3,3.5,white);line(-3,-8,-3,-4,2,ink);line(3,-8,3,-4,2,ink)
        line(-6,6,-2,10);line(-2,10,6,6)
    }
}
