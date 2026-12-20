#include <cstdio>
#include <cmath>
#include <algorithm>
#include <random>
using namespace std;
constexpr int W=2560,H=1360;
float map_[H][W][3];
unsigned hsh(unsigned x){x^=x>>16; x*=0x7feb352dU; x^=x>>15; x*=0x846ca68bU; return x^(x>>16);}
float at(int x,int y){return (hsh(x+57367u*y)%65536)/65535.f;}
double noise(double x,double y){
 int a=floor(x),b=floor(y);
 double u=x-a,v=y-b;
 u=u*u*(3-2*u);v=v*v*(3-2*v);
 return (at(a,b)*(1-u)+at(a+1,b)*u)*(1-v)+(at(a,b+1)*(1-u)+at(a+1,b+1)*u)*v;
}
double dust(double x,double y){
 double f=0,amp=.53;
 for(int k=0;k<8;++k){f+=noise(x,y)*amp;amp*=.54;double a=x*1.73+y*1.31;x=a;y=2.1*y-.73*x+257;}
 return f;
}
int main(){
 printf("P6\n%d %d\n255\n",W,H);
 for(int j=0;j<H;++j)for(int i=0;i<W;++i){
  double x=(i-W*.5)/H,y=j/double(H);
  auto p=map_[j][i];
  double neb=dust(3*x,5*y-2*x);
  double v=y-.41+.29*x+.165*neb;
  double mist=exp(-v*v*8)*pow(neb,2.4);
  double base=15+5*neb+at(i,j)*2-4*y;
  double d=hypot(x+.25,y-3.68)-2.94;
  double limb=exp(-fabs(d)*10)+.47*exp(-fabs(d)*104)+.68*exp(-fabs(d)*700);
  double light=(1.34+.87*x)*exp(-x*x*.6);
  double space=d>0?1:.24;
  double cool=mist*space*22+light*limb*18;
  p[0]=base+cool*.74;p[1]=base+cool*.92+2;p[2]=base+cool*1.3+6;
 }
 mt19937 gen(913);uniform_real_distribution<double> r(0,1);
 for(int n=0;n<2500;++n){
  int i=gen()%(W-16)+8,j=gen()%(H-16)+8;
  double s=pow(r(gen),8),a=(.15+.85*s)*110;
  if(hypot((i-W*.5)/H+.25,j/double(H)-3.68)<2.94)continue;
  double t=r(gen);
  for(int x=-7;x<=7;x++)for(int y=-7;y<=7;y++){
   double k=(x*x+y*y)/(1.0+.9*s),l=a*(exp(-k)+.085*exp(-k*.114));
   auto p=map_[j+y][i+x];p[0]+=l*(.82+.31*t);p[1]+=l;p[2]+=l*(1.17-.22*t);
  }
 }
 for(auto& row:map_)for(auto& pix:row)for(float v:pix)putchar(int(clamp(v,0.f,255.f)));
}
