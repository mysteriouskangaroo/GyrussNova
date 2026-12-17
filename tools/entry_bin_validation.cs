using System;
using System.Collections.Generic;
public static class EntryBinValidator {
 public class Route { public int id,reverse,phase,stream,offset; public bool inner; public int[] a,r; }
 struct Point { public bool valid; public int left,top,x,y; }
 struct Cue { public int address,head; }
 static List<Route> routes=new List<Route>(); static Point[] points=new Point[65536];
 public static long Checked,Accepted; public static double MaximumError; static long trialCount; static double trialError;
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
 static int Gate(Route c,int rotation,int af,int rf) {
  // Live forecast tests the crossing after each of its64 steps, including64.
  for(int k=0;k<c.a.Length-16&&k<(c.inner?65:64);k++) { int ix=Index(c,rotation,af,rf,k),r=ix>>8;
   if((c.inner?r<=168:r>=40&&r<45)&&points[ix].valid)return k;
  } return -1;
 }
 static Cue MakeCue(Route c,int rotation) {
  int k=Gate(c,rotation,0,0);if(k<0)throw new Exception("No reference gate");
  int ix=Index(c,rotation,0,0,k);Point p=points[ix];
  { // Marker lies on the selected24px inner or111px ship-orbit gate.
   int a=ix&255; p=c.inner?innerPoints[a]:outerPoints[a];
  }
  int x=Math.Max(0,Math.Min(200,p.left-1)), y=Math.Max(24,Math.Min(248,p.top+7));
  int address=0x8400+((239-x)/8)*32+y/8-32;
  return new Cue{address=address,head=((ix+c.offset+8)&255)/16};
 }
 static Point[] innerPoints=new Point[256],outerPoints=new Point[256];
 public static void SetupInner(byte[] sub) {
  foreach(int radius in new int[]{24,108})for(int a=0;a<256;a++) {
   int x=radius*sub[0x401+a*2]/256,y=radius*sub[0x601+a*2]/256;
   if(sub[0x400+a*2]>=128)x=-x;if(sub[0x600+a*2]>=128)y=-y;
   Point p=new Point{valid=true,left=((120+x)&255)-17,top=(124+y)&255,x=x,y=y};
   if(radius==24)innerPoints[a]=p;else outerPoints[a]=p;
  }
 }
 static bool Overlap(Point p,Cue q,bool inner,int shift) {
  int wx=232-((q.address-0x8400)/32)*8,wy=(q.address%32)*8;
  int l=Math.Max(0,p.left),r=Math.Min(223,p.left+15),right=wx+7;
  if(wx>r||right<l)return false;
  int top=(p.top-shift)&255,second=(top+8)&255;
  return wy<=Math.Min(255,top+7)&&wy+7>=top||wy<=Math.Min(255,second+7)&&wy+7>=second;
 }
 static bool Check(Route c,int rotation,Cue cue) {
  // Include the final paired-stream adjustment in the HUD clearance proof.
  if(cue.address%32<3)return false;
  // Reject bad proposals at fractional corners before the exhaustive scan.
  // Accepted proposals still execute all65536 combinations below.
  for(int corner=0;corner<4;corner++) {
   int af=(corner&1)*255,rf=(corner>>1)*255,k=Gate(c,rotation,af,rf);
   if(k<0)return false;
   Point p=points[Index(c,rotation,af,rf,k)];
   if(!Overlap(p,cue,c.inner,0)||!Overlap(p,cue,c.inner,4))return false;
   Point end=points[Index(c,rotation,af,rf,k+16)];
   double direction=Math.Atan2(end.y-p.y,end.x-p.x)*180/Math.PI;
   if(Math.Abs(((cue.head*22.5-direction+540)%360)-180)>30)return false;
  }
  for(int af=0;af<256;af++)for(int rf=0;rf<256;rf++) {
   Checked++;trialCount++;int k=Gate(c,rotation,af,rf);if(k<0)return false;
   Point p=points[Index(c,rotation,af,rf,k)];
   if(!Overlap(p,cue,c.inner,0)||!Overlap(p,cue,c.inner,4))return false;
   Point end=points[Index(c,rotation,af,rf,k+16)];
   double direction=Math.Atan2(end.y-p.y,end.x-p.x)*180/Math.PI;
   double err=Math.Abs(((cue.head*22.5-direction+540)%360)-180);
   if(err>30)return false;if(err>trialError)trialError=err;
  }return true;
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
    if(second!=null&&(one.address==two.address||Math.Abs(one.address-two.address)==32))two.address^=1;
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
    if(second!=null&&(one.address==two.address||Math.Abs(one.address-two.address)==32))two.address^=1;
    foreach(Route c in routes)if(c.id==id&&c.reverse==reverse) {
     if(!Check(c,rotation,c.stream==0?one:two)){valid=false;break;}
    }
   }
   if(valid){Accepted+=trialCount;MaximumError=Math.Max(MaximumError,trialError);return bias;}
  }return -1;
 }
 public static void Prove(int id,int[] bins) {
  if(bins.Length!=4)throw new Exception("Four bins required");
  trialCount=0;trialError=0;
  foreach(int rotation in bins)for(int reverse=0;reverse<2;reverse++) {
   Route first=routes.Find(c=>c.id==id&&c.reverse==reverse&&c.phase==0&&c.stream==0);
   Route second=routes.Find(c=>c.id==id&&c.reverse==reverse&&c.phase==0&&c.stream==1);
   Cue one=MakeCue(first,rotation),two=second==null?one:MakeCue(second,rotation);
   if(second!=null&&(one.address==two.address||Math.Abs(one.address-two.address)==32))two.address^=1;
   foreach(Route c in routes)if(c.id==id&&c.reverse==reverse)
    if(!Check(c,rotation,c.stream==0?one:two))throw new Exception("Unsafe bin formation="+id+" rotation="+rotation+" reverse="+reverse+" phase="+c.phase+" stream="+c.stream);
  }
  Accepted+=trialCount;MaximumError=Math.Max(MaximumError,trialError);
 }
}
