using System;
using System.Collections.Generic;
public static class EntryBinValidator {
 public class Route { public int id,reverse,phase,stream,offset; public bool inner; public int[] a,r; }
 struct Point { public bool valid; public int left,top,x,y; }
 struct Cue { public int address,head,bearing; public bool single,arrowLeft; }
 static List<Route> routes=new List<Route>(); static Point[] points=new Point[65536];
 public static int MaximumCenterSteps,MaximumOuterSteps;
 public const int MaximumCrossingDistance=0; // Only the first gate tick is accepted.
  public static long Checked,Accepted,EvaluatedFractionClasses; public static double MaximumError; static long trialCount; static double trialError;
 public static void Setup(byte[] sub) {
  for(int r=0;r<256;r++)for(int a=0;a<256;a++) {
   int radius=sub[r], mx=radius*sub[0x401+a*2]/256,my=radius*sub[0x601+a*2]/256;
   bool nx=sub[0x400+a*2]>=128,ny=sub[0x600+a*2]>=128;
   int x=nx?-mx:mx,y=ny?-my:my,rawY=(120+x)&255,rawX=(124+y)&255;
   points[r*256+a]=new Point {valid=(nx?mx<=128:mx<128)&&(ny?my<=128:my<128)&&rawY>=2&&rawY<=240,left=rawY-17,top=rawX,x=x,y=y};
  }
 }
 public static void Add(int id,int reverse,int phase,int stream,int offset,bool inner,int[] a,int[] r) {
  routes.Add(new Route{id=id,reverse=reverse,phase=phase,stream=stream,offset=offset,inner=inner,a=a,r=r});
 }
 static int Index(Route c,int rotation,int af,int rf,int k) {
  int a=(((c.a[k]+af)&65535)>>8)+rotation; int r=((c.r[k]+rf)&65535)>>8;
  return r*256+(a&255);
 }
 static bool HighCurl(Route c) { return c.id%48==12 || c.id%48==14; }
 static int Limit(Route c) {
  int id=c.id%48;
  return HighCurl(c)?202:id>=12&&id<20?207:186;
 }
 static int Gate(Route c,int rotation,int af,int rf) {
  // Live forecast tests the crossing after each of its64 steps, including64.
  for(int k=0;k<c.a.Length-16&&k<(c.inner?65:64);k++) { int ix=Index(c,rotation,af,rf,k),r=ix>>8;
   if((c.inner?r<=Limit(c):r>=40&&r<45)&&points[ix].valid)return k;
  } return -1;
 }
 static bool SingleInner(Route c) { return c.inner && !routes.Exists(other=>other.id==c.id && other.stream==1); }
 static Cue MakeCue(Route c,int rotation) {
  int k=Gate(c,rotation,0,0);if(k<0)throw new Exception("No reference gate");
  int ix=Index(c,rotation,0,0,k);Point p=points[ix];
  { // Marker lies on the selected 15/16/19px inner or111px ship-orbit gate.
   int a=ix&255; p=!c.inner?outerPoints[a]:!SingleInner(c)?pairPoints[a]:HighCurl(c)?innerPoints[a]:lowPoints[a];
  }
  bool single=SingleInner(c);
  int x=p.left+8, y=Math.Max(24,Math.Min(248,p.top+(c.inner?4:7)));
  // Place the arrow on the crossing first. Choose the neighbor on
  // the side containing more of the actual ship, including at the edges.
  if(x>=8&&x<86)x+=x<40?-3:x<64?-1:1;
  int arrow=0x8400+((239-x)/8)*32+y/8;
  bool arrowLeft=(x&4)!=0;
  if(c.id%48==13 || c.id%48==15) {
   // The signed direction offset already includes route reflection.
   arrowLeft=(p.y>=0)==(c.offset>0);
  }
  int address=arrowLeft?arrow:arrow+32;
  if(address<0x8460||address>=0x87c0)throw new Exception("Hidden preview column");
  return new Cue{address=address,bearing=ix&255,arrowLeft=arrowLeft,single=single,head=((ix+Math.Min(127,c.offset)+8)&255)/16};
 }
 static Point[] lowPoints=new Point[256],innerPoints=new Point[256],pairPoints=new Point[256],outerPoints=new Point[256];
 public static void SetupInner(byte[] sub) {
  foreach(int radius in new int[]{15,16,19,108})for(int a=0;a<256;a++) {
   int x=radius*sub[0x401+a*2]/256,y=radius*sub[0x601+a*2]/256;
   if(sub[0x400+a*2]>=128)x=-x;if(sub[0x600+a*2]>=128)y=-y;
   Point p=new Point{valid=true,left=((120+x)&255)-17,top=(124+y)&255,x=x,y=y};
   if(radius==15)lowPoints[a]=p;else if(radius==16)innerPoints[a]=p;else if(radius==19)pairPoints[a]=p;else outerPoints[a]=p;
  }
 }
 static bool Overlap(Point p,Cue q,int shift) {
  int x=232-((q.address-0x8400)/32)*8,wy=(q.address%32)*8;
  int ax=x+(q.arrowLeft?0:8),wx=x+(q.arrowLeft?8:0);
  int l=Math.Max(0,p.left),r=Math.Min(223,p.left+15);
  if(ax>r||ax+7<l||wx>r||wx+7<l)return false;
  if(q.single && (ax+3<l || ax+4>r))return false;
  int top=(p.top-shift)&255,second=(top+8)&255;
  if(q.single && (wy+3<top || wy+4>top+15))return false;
  return wy<=Math.Min(255,top+7)&&wy+7>=top||wy<=Math.Min(255,second+7)&&wy+7>=second;
 }
 // The gate selects one tick. Require both tiles to intersect the same
 // ship at that tick in both centering modes. Check() measures direction
 // from that exact pose, so a later turn cannot mask an incorrect arrow.
 static int Crossing(Route c,int rotation,int af,int rf,Cue cue) {
  int gate=Gate(c,rotation,af,rf);
  if(gate<0)return -1;
  Point arrival=points[Index(c,rotation,af,rf,gate)];
  return Overlap(arrival,cue,0)&&Overlap(arrival,cue,4)?gate:-1;
 }
 static void Separate(Cue first,ref Cue second) {
  // Addresses are left tiles in reverse column order. Mirror the packed
  // comparison, ignoring the pending arrow-side flags in both high bytes.
  if(((second.address-first.address+32)&0x3f9f)==0)second.address^=1;
 }
 static bool Check(Route c,int rotation,Cue cue) {
  // Include the final paired-stream adjustment in the HUD clearance proof.
  if(cue.address%32<3)return false;
  // Reject bad proposals at fractional corners before the exhaustive scan.
  // Accepted proposals still execute all65536 combinations below.
  for(int corner=0;corner<4;corner++) {
   int af=(corner&1)*255,rf=(corner>>1)*255,k=Crossing(c,rotation,af,rf,cue);
   if(k<0)return false;
   Point p=points[Index(c,rotation,af,rf,k)];
   Point end=points[Index(c,rotation,af,rf,k+16)];
   double direction=Math.Atan2(end.y-p.y,end.x-p.x)*180/Math.PI;
   if(Math.Abs(((cue.head*22.5-direction+540)%360)-180)>30)return false;
  }
  int[] aa=FractionClasses(c.a),rr=FractionClasses(c.r);
  for(int ai=0;ai<aa.Length;ai++)for(int ri=0;ri<rr.Length;ri++) {
   int af=aa[ai],rf=rr[ri];
   int weight=((ai+1<aa.Length?aa[ai+1]:256)-af)*((ri+1<rr.Length?rr[ri+1]:256)-rf);
   Checked+=weight;trialCount+=weight;EvaluatedFractionClasses++;
   int k=Crossing(c,rotation,af,rf,cue);if(k<0)return false;
   int ix=Index(c,rotation,af,rf,k);
   // Measure the firing line separately from the 16-step movement arrow.
   int steps=Math.Abs(((ix-cue.bearing+128)&255)-128);
   if(c.inner) {
    MaximumCenterSteps=Math.Max(MaximumCenterSteps,steps);
    if(steps>1)return false;
   } else {
    MaximumOuterSteps=Math.Max(MaximumOuterSteps,steps);
    if(steps>3)return false;
   }
   Point p=points[ix];
   Point end=points[Index(c,rotation,af,rf,k+16)];
   double direction=Math.Atan2(end.y-p.y,end.x-p.x)*180/Math.PI;
   if(c.id%48==13 || c.id%48==15) {
    // Compare centers throughout the outward segment. A crossing alone
    // would allow the following frames to pass closer to the D.
    int left=232-((cue.address-0x8400)/32)*8;
    for(int t=0;t<=16;t++) {
     int delta=points[Index(c,rotation,af,rf,k+t)].left-left;
     if(cue.arrowLeft ? delta>0 : delta<0)return false;
    }
   }
   double err=Math.Abs(((cue.head*22.5-direction+540)%360)-180);
   if(err>30)return false;if(err>trialError)trialError=err;
  }return true;
 }
 public static int[] FractionClasses(int[] path) {
  // Every projected integer coordinate is identical inside each interval.
  // Enumerate ALL carry boundaries across the complete trajectory. Weighting
  // one representative per class covers every input, not a fractional sample.
  SortedSet<int> cuts=new SortedSet<int>();cuts.Add(0);
  foreach(int value in path)if((value&255)!=0)cuts.Add(256-(value&255));
  int[] result=new int[cuts.Count];cuts.CopyTo(result);
  for(int i=0;i<result.Length;i++) {
   int end=i+1<result.Length?result[i+1]:256;
   foreach(int value in path)for(int fraction=result[i];fraction<end;fraction++)
    if((((value+fraction)&65535)>>8)!=(((value+result[i])&65535)>>8))
     throw new Exception("Fraction class changes a projected coordinate");
  }return result;
 }
 public static int[] Safe(int id) {
  List<int> safe=new List<int>();
  for(int rotation=0;rotation<128;rotation+=4) {
   bool valid=true;
   for(int rev=0;rev<2&&valid;rev++)for(int side=0;side<2&&valid;side++) {
    int r=rotation+side*128;
    Route first=routes.Find(c=>c.id==id&&c.reverse==rev&&c.phase==0&&c.stream==0);
    Route second=routes.Find(c=>c.id==id&&c.reverse==rev&&c.phase==0&&c.stream==1);
    Cue one=MakeCue(first,r),two=second==null?one:MakeCue(second,r);
    if(second!=null)Separate(one,ref two);
    foreach(Route c in routes)if(c.id==id&&c.reverse==rev)if(!Check(c,r,c.stream==0?one:two)){valid=false;break;}
   }
   if(valid)safe.Add(rotation);
  }return safe.ToArray();
 }
 public static void SetOffset(int id,int offset,int previous) {
  foreach(Route c in routes)if(c.id==id)c.offset=c.offset/previous*offset;
 }
 public static int Pick(int id) {
  for(int bias=0;bias<64;bias+=4) {
   trialCount=0;trialError=0;bool valid=true;
   for(int reverse=0;reverse<2&&valid;reverse++)for(int rotation=bias;rotation<256&&valid;rotation+=64) {
    Route first=routes.Find(c=>c.id==id&&c.reverse==reverse&&c.phase==0&&c.stream==0);
    Route second=routes.Find(c=>c.id==id&&c.reverse==reverse&&c.phase==0&&c.stream==1);
    Cue one=MakeCue(first,rotation),two=second==null?one:MakeCue(second,rotation);
    if(second!=null)Separate(one,ref two);
    foreach(Route c in routes)if(c.id==id&&c.reverse==reverse) {
     if(!Check(c,rotation,c.stream==0?one:two)){valid=false;break;}
    }
   }
   if(valid){Accepted+=trialCount;MaximumError=Math.Max(MaximumError,trialError);return bias;}
  }return -1;
 }
 public static void Prove(int id,int[] bins) {
  if(bins.Length!=16)throw new Exception("Sixteen bins required");
  for(int i=0;i<16;i++)if(bins[i]!=i*16)throw new Exception("Bins must be evenly spaced around the full circle");
  trialCount=0;trialError=0;
  foreach(int rotation in bins)for(int reverse=0;reverse<2;reverse++) {
   Route first=routes.Find(c=>c.id==id&&c.reverse==reverse&&c.phase==0&&c.stream==0);
   Route second=routes.Find(c=>c.id==id&&c.reverse==reverse&&c.phase==0&&c.stream==1);
   Cue one=MakeCue(first,rotation),two=second==null?one:MakeCue(second,rotation);
   if(second!=null)Separate(one,ref two);
   foreach(Route c in routes)if(c.id==id&&c.reverse==reverse)
    if(!Check(c,rotation,c.stream==0?one:two))throw new Exception("Unsafe bin formation="+id+" rotation="+rotation+" reverse="+reverse+" phase="+c.phase+" stream="+c.stream);
  }
  Accepted+=trialCount;MaximumError=Math.Max(MaximumError,trialError);
 }
}
