// macOS. Compile with swiftc window_demo.swift -o animate. Run from NBA_Triples.
// ./animate reference/example.csv reference/orders.csv windows.mp4
// No portraits or player footage. The animation reads shot flags and permutation counts.
import AppKit
import AVFoundation
import CoreText
import CoreVideo
let args = CommandLine.arguments
guard args.count == 4 else { fatalError("supply example.csv orders.csv output.mp4") }
func rows(_ file:String) -> [[Int]] {
    let r=try! String(contentsOfFile:file,encoding:.utf8)
    return r.split(whereSeparator: {$0.isNewline}).dropFirst().map { $0.split(separator:",").map {Int($0)!} }
}
let flags=rows(args[1]).map{$0[9]}
let records=rows(args[2])
func windows(_ seq:[Int])->[Int] {(0...7).filter{seq[$0]+seq[$0+1]+seq[$0+2]==3}}
let starts=windows(flags)
precondition(starts == [1,2,7] && records.count==120 && flags.count==10)
let orders=(0..<120).map{records[($0*47+33)%120]}
var tally=[[Int]](repeating:[Int](repeating:0,count:6),count:121)
for j in 0..<120 {
    precondition(orders[j][10]==windows(orders[j]).count)
    tally[j+1]=tally[j]
    tally[j+1][orders[j][10]]+=1
}
precondition(tally[120]==[4,24,40,36,12,4])
let W=1920, H=1080, fps=30, seconds=18
let out=URL(fileURLWithPath:args[3])
let writer=try! AVAssetWriter(outputURL:out,fileType:.mp4)
let opts:[String:Any]=[AVVideoCodecKey:AVVideoCodecType.h264,AVVideoWidthKey:W,AVVideoHeightKey:H,AVVideoCompressionPropertiesKey:[AVVideoAverageBitRateKey:5800000,AVVideoMaxKeyFrameIntervalKey:30,AVVideoProfileLevelKey:AVVideoProfileLevelH264HighAutoLevel]]
let track=AVAssetWriterInput(mediaType:.video,outputSettings:opts)
track.expectsMediaDataInRealTime=false
let settings:[String:Any]=[kCVPixelBufferPixelFormatTypeKey as String:kCVPixelFormatType_32BGRA,kCVPixelBufferWidthKey as String:W,kCVPixelBufferHeightKey as String:H,kCVPixelBufferCGImageCompatibilityKey as String:true,kCVPixelBufferCGBitmapContextCompatibilityKey as String:true]
let adapter=AVAssetWriterInputPixelBufferAdaptor(assetWriterInput:track,sourcePixelBufferAttributes:settings)
writer.add(track)
precondition(writer.startWriting(),"\(String(describing:writer.error))")
writer.startSession(atSourceTime:.zero)
let colorspace=CGColorSpaceCreateDeviceRGB()
let dark=0x10283F, white=0xFAFCFC, muted=0xBED4E2, warm=0xFFAC64, blue=0x6DCFE9, lineCol=0x31516A, gray=0x89A5BF
func color(_ hex:Int,_ alpha:Double=1)->CGColor{
    CGColor(red:CGFloat((hex>>16)&255)/255,green:CGFloat((hex>>8)&255)/255,blue:CGFloat(hex&255)/255,alpha:alpha)
}
func clip(_ t:Double)->Double {max(0,min(1,t))}
func ease(_ t:Double)->Double {let a=clip(t);return a*a*(3-2*a)}
func render(_ c:CGContext,_ frame:Int) {
    let t=Double(frame)/Double(fps)
    func label(_ str:String,_ x:Double,_ y:Double,_ size:Double,_ shade:Int=white,_ face:String="STHeitiSC-Medium",_ align:Double=0.0) {
        let attrs:[NSAttributedString.Key:Any]=[.font:NSFont(name:face,size:size) ?? NSFont.boldSystemFont(ofSize:size),.foregroundColor:NSColor(cgColor:color(shade))!]
        let line=CTLineCreateWithAttributedString(NSAttributedString(string:str,attributes:attrs))
        let w=CTLineGetTypographicBounds(line,nil,nil,nil)
        c.textMatrix = .identity
        c.textPosition=CGPoint(x:x-w*align,y:1080-y)
        CTLineDraw(line,c)
    }
    func bar(_ x:Double,_ y:Double,_ width:Double,_ height:Double,_ col:Int) {
        c.setFillColor(color(col));c.fill(CGRect(x:x,y:1080-y-height,width:width,height:height))
    }
    func stroke(_ x:Double,_ y:Double,_ x2:Double,_ y2:Double,_ col:Int,_ width:Double) {
        c.setStrokeColor(color(col));c.setLineWidth(width);c.move(to:CGPoint(x:x,y:1080-y));c.addLine(to:CGPoint(x:x2,y:1080-y2));c.strokePath()
    }
    func dot(_ x:Double,_ y:Double,_ radius:Double,_ hit:Int) {
        let box=CGRect(x:x-radius,y:1080-y-radius,width:2*radius,height:2*radius)
        if hit==1 {c.setFillColor(color(warm));c.fillEllipse(in:box)}
        else {
            c.setStrokeColor(color(gray)); c.setLineWidth(radius*0.085);c.strokeEllipse(in:box)
            let r=radius*0.335
            stroke(x-r,y-r,x+r,y+r,gray,radius*0.089);stroke(x-r,y+r,x+r,y-r,gray,radius*0.089)
        }
    }
    let english="AvenirNext-DemiBold",cn="STHeitiSC-Medium"
    bar(0,0,1920,1080,dark)
    c.setLineCap(.round)
    if t<9.0 {
        let a=1-ease((t-8.6)/0.4)
        c.setAlpha(a)
        label("老鹰对勇士     2024.11.20",122,118,36,muted)
        label("10 投 7 中，能数出几次三连中？",118,238,78)
        let base=190.0, step=170.0
        for i in 0..<10 {
            let x=base+step*Double(i)
            let enter=ease((t-Double(i)*0.127)/0.32)
            c.saveGState();c.setAlpha(enter*a)
            dot(x,518+(1-enter)*24,47,flags[i])
            label(String(i+1),x,643,40,muted,english,0.5)
            c.restoreGState()
        }
        let times=[1.85,3.7,5.65]
        for k in 0..<3 {
            let v=ease((t-times[k])/0.47)
            if v>0 {
                let x=base+step*Double(starts[k])-45, end=x+step*2+90, below=k==1
                let y=below ? 702.0:412.0
                let col=below ? blue:warm
                stroke(x,y,x+(end-x)*v,y,col,5)
                stroke(x,y,x,y+(below ? -18:18),col,5)
                if v>0.98 {stroke(end,y,end,y+(below ? -18:18),col,5)}
                c.saveGState();c.setAlpha(v*a)
                label("第 \(starts[k]+1) 至 \(starts[k]+3) 投",(x+end)/2,below ? 768:372,42,col,cn,0.5)
                c.restoreGState()
            }
        }
        let txt=t<1.85 ? "每次看相邻三投，三投全中就计一次。" : (t<3.7 ? "第 2、3、4 投都命中，记 1 次。" : (t<5.65 ? "窗口右移一投。重叠的两球可以再次计入。" : "四连中贡献 2 次，最后三投再贡献 1 次。"))
        label(txt,120,937,46)
        let count=times.filter{t >= $0}.count
        label("共 \(count) 次",1776,944,78,warm,cn,1)
    } else {
        c.setAlpha(ease((t-9)/0.38))
        label("固定 10 投 7 中，只打乱命中顺序",119,153,70)
        let n=max(0,min(120,Int((t-9.45)*30)))
        let total=tally[n]
        label("排列数",135,297,37,muted)
        for j in 0...4 {
            let y=837-Double(j)*119
            stroke(215,y,1170,y,lineCol,2)
            label(String(j*10),188,y+12,33,muted,english,1)
        }
        for j in 0..<6 {
            let x=300.0+Double(j)*155
            let h=Double(total[j])*11.9
            let col=j<3 ? blue:warm
            bar(x-51,837-h,102,h,col)
            if n>0 {label(String(total[j]),x,817-h,42,col,english,0.5)}
            label(String(j),x,903,42,white,english,0.5)
        }
        label("每种排列中的三连中次数",687,1004,39,muted,cn,0.5)
        label("已枚举 \(n) / 120 种",1260,300,40,muted)
        let current=n<120 ? Array(orders[max(n-1,0)].prefix(10)) : flags
        for i in 0..<10 {dot(1280+Double(i)*53,386,17,current[i])}
        if n<120 {
            label("当前排列有 \(windows(current).count) 次三连中",1260,510,42)
            label("橙色表示至少 3 次",1260,665,40,warm)
        } else {
            label("至少达到实测的 3 次",1260,510,43)
            label("36 + 12 + 4 = 52",1257,623,54,warm,english)
            let a=ease((t-13.8)/0.5)
            c.setAlpha(a)
            label("43.33%",1249,799,133,warm,"AvenirNext-Bold")
            label("120 种排列中有 52 种",1260,903,42)
            label("达到或超过实测次数。",1260,965,42)
        }
    }
}
for frame in 0..<(fps*seconds) {
    autoreleasepool {
        while !track.isReadyForMoreMediaData {
            if writer.status == .failed {fatalError("\(String(describing:writer.error))")}
            Thread.sleep(forTimeInterval:0.002)
        }
        var pb:CVPixelBuffer?
        precondition(CVPixelBufferPoolCreatePixelBuffer(nil,adapter.pixelBufferPool!,&pb)==kCVReturnSuccess)
        let buffer=pb!
        CVPixelBufferLockBaseAddress(buffer,[])
        let ctx=CGContext(data:CVPixelBufferGetBaseAddress(buffer),width:W,height:H,bitsPerComponent:8,bytesPerRow:CVPixelBufferGetBytesPerRow(buffer),space:colorspace,bitmapInfo:CGImageAlphaInfo.premultipliedFirst.rawValue|CGBitmapInfo.byteOrder32Little.rawValue)!
        render(ctx,frame)
        CVPixelBufferUnlockBaseAddress(buffer,[])
        precondition(adapter.append(buffer,withPresentationTime:CMTime(value:CMTimeValue(frame),timescale:CMTimeScale(fps))),"\(String(describing:writer.error))")
    }
}
track.markAsFinished()
let sem=DispatchSemaphore(value:0)
writer.finishWriting{sem.signal()}
sem.wait()
precondition(writer.status == .completed,"\(String(describing:writer.error))")
print("Wrote \(fps*seconds) frames, \(seconds) seconds.")
