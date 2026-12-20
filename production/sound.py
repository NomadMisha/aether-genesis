"""Generate original instrument recordings and cyclic score."""
from pathlib import Path
import numpy as np
from scipy.io.wavfile import write
from scipy.signal import butter,sosfilt
from subprocess import run
from tempfile import NamedTemporaryFile
D=Path(__file__).resolve().parents[1]/'game'/'sound'
D.mkdir(exist_ok=True)
sr=44100
rng=np.random.default_rng(1284)
def time(sec):return np.arange(int(sr*sec))/sr
def env(t,atk,dec):return (1-np.exp(-t/atk))*np.exp(-t/dec)
def f(n):return 440*2**((n-69)/12)
def wave(t,hz):return np.sin(2*np.pi*hz*t)
def room(x):
 y=np.zeros((len(x),2))
 for k in range(2):
  y[:,k]=x
  for i in range(21):
   dt=.017+i*.015+rng.random()*.011
   a=int(sr*dt)
   y[a:,k]+=x[:-a]*rng.uniform(.06,.19)*np.exp(-dt*7)*(-1 if i%3==0 else 1)
 return y
def air(t,lo=1100,hi=8800):
 return sosfilt(butter(2,[lo,hi],fs=sr,btype='band',output='sos'),rng.normal(size=len(t)))
def mix(name,x,peak=.48):
 if x.ndim==1:x=room(x)
 x=x.copy()
 x[-1600:]*=np.linspace(1,0,1600)[:,None]
 x=(np.tanh(x*1.1/np.abs(x).max())*peak*32760).astype(np.int16)
 write(D/(name+'.wav'),sr,x)
def bell(t,hz,mat=0,d=.31):
 shapes=[[1,2.01,2.74,4.52,6.32],[1,1.51,2.1,3.8,5.15],[1,2.02,3.07,5.2],[1,2,3.04,4.07,6],[1,2.69,3.78,5.13],[1,2.003,2.98,5.44]]
 x=np.zeros(len(t))
 for i,r in enumerate(shapes[mat]):
  x+=wave(t,hz*r)*(1. if i==0 else .44/(i**1.25))*env(t,.0022,d/(1+i*.7))
 return x
for i,key in enumerate([74,69,76,71,81,78]):
 t=time(1.47)
 hz=f(key)
 x=bell(t,hz,i,[.16,.19,.22,.29,.27,.39][i])
 x+=wave(t,hz/2)*env(t,.002,.075)*.68
 x+=air(t,2200,13000)*env(t,.0009,.025)*[.32,.19,.028,.05,.22,.08][i]
 if i==2:
  for j,h in enumerate([630,920,1120]):
   u=np.maximum(0,t-.039*j);x+=.51*wave(u,h*(1+.72*u))*env(u,.004,.046)
 if i==0 or i==4:
  for j in range(5):
   u=np.maximum(0,t-.014*j);x+=.14*bell(u,rng.uniform(1460,3300),i,.046)
 mix('cut'+str(i),x,.45)
t=time(.47)
mix('touch',bell(t,f(86),2,.039)+.61*bell(t,440,4,.023),.21)
mix('switch',air(t,400,3200)*env(t,.018,.036)+.7*wave(t,220+520*t)*env(t,.012,.029),.24)
mix('return',wave(t,235-300*t)*env(t,.005,.066)+.3*bell(t,478,1,.054),.24)
mix('settle',air(t,380,2200)*env(t,.001,.02)+.92*bell(t,330,3,.03),.17)
t=time(1.78)
mix('nova',air(t,200,5300)*env(t,.078,.14)*.72+wave(t,62+128*np.exp(-15*t))*env(t,.003,.17)+.26*bell(t,440,0,.4),.59)
mix('fracture',.63*air(t,330,7500)*env(t,.001,.052)+.6*bell(t,147,1,.081),.39)
for name,keys in [('accord',[62,69,76,81]),('dawn',[62,66,69,76,81,86]),('dusk',[59,57,54])]:
 t=time(2.95)
 x=np.zeros(len(t))
 for j,key in enumerate(keys):
  u=np.maximum(0,t-j*(.048 if name=='accord' else .139))
  x+=bell(u,f(key),5,.51)+.38*wave(u,f(key-12))*env(u,.024,.4)
 mix(name,x,.39 if name!='dawn' else .55)
N=sr*48
buf=np.zeros((N,2))
def put(x,onset,pan):
 i=(np.arange(len(x))+int(onset*sr))%N
 buf[i,0]+=x*np.sqrt(1-pan)
 buf[i,1]+=x*np.sqrt(pan)
for j,chord in enumerate([[38,45,54,64],[35,42,50,57],[31,43,50,59],[33,45,52,62],[38,45,54,61],[35,45,50,57],[31,38,47,54],[33,40,47,52]]):
 for k,key in enumerate(chord):
  t=time(11.9)
  fade=np.sin(np.pi*t/11.9)**2
  hz=f(key)
  x=wave(t,hz)*(1+.13*np.sin(2*np.pi*.26*t))+.43*wave(t,hz*1.003)+.14*wave(t,2*hz+.48)
  put(fade*x/(1+.43*k),6*j+k*.19,.28+.44*rng.random())
 for k,key in enumerate([chord[2]+12,chord[3]+12,chord[1]+24]):
  t=time(4.5)
  put(.13*bell(t,f(key),5,.9)*np.minimum(1,4.5-t),j*6+1.5*k+rng.uniform(0,.14),.21+.53*rng.random())
with NamedTemporaryFile(suffix='.wav') as tmp:
 write(tmp.name,sr,(buf*22500/np.max(np.abs(buf))).astype(np.int16))
 run(['ffmpeg','-loglevel','error','-y','-i',tmp.name,'-c:a','libvorbis','-q:a','5',str(D/'orbit.ogg')],check=True)
