"""Glass fold, air rush, silver strike. All sounds synthesized at 44.1 kHz."""
from pathlib import Path
import numpy as np
from scipy.io.wavfile import write
from scipy.signal import butter,sosfilt
sr=44100
rng=np.random.default_rng(411)
out=Path(__file__).resolve().parents[1]/'game'/'sound'
def track(n):
    return np.arange(int(n*sr))/sr
def ring(t,hz,tau):
    return (np.sin(t*hz*2*np.pi)+.24*np.sin(t*hz*4.014*np.pi))*(1-np.exp(-420*t))*np.exp(-t/tau)
def hiss(t,lo,hi):
    return sosfilt(butter(2,[lo,hi],fs=sr,btype='band',output='sos'),rng.normal(size=len(t)))
def store(name,x,gain):
    x[-256:]*=np.linspace(1,0,256)
    x=x/np.max(abs(x))
    room=np.roll(x,1190)*.15
    room[:1190]=0
    write(out/(name+'.wav'),sr,(np.column_stack([x+room,x+.7*room])*gain*32760).astype(np.int16))
t=track(.68)
store('fold',ring(t,880,.115)+.85*ring(np.maximum(0,t-.057),1318.51,.124)+.16*hiss(t,3500,9000)*np.exp(-t*24),.32)
t=track(.61)
u=t/.61
rush=hiss(t,380,2200)*.78+.23*hiss(t,2300,5100)
whistle=np.sin(2*np.pi*(308*t+242*t*t-358*t**3))
store('glide',(rush+.096*whistle)*np.sin(np.pi*u)**1.85*(.6+.75*u),.29)
t=track(.49)
store('strike',ring(t,1174.66,.08)+.61*ring(t,1760,.098)+1.4*ring(t,147,.043)+.7*hiss(t,900,5200)*np.exp(-t*48),.42)
