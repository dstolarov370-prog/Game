"""Author the original sound bank. Python 3 + numpy/scipy and FFmpeg/libvorbis.
No samples, scores, external audio or network input. All times in seconds.
"""
import subprocess
from pathlib import Path

import numpy as np
from scipy import signal

DEST = Path(__file__).resolve().parents[1] / 'game' / 'sound' / 'bank'
DEST.mkdir(parents=True, exist_ok=True)
SR = 44100
rng = np.random.default_rng(19980528)
u = rng.uniform
sin = np.sin
exp = np.exp
tau = 2 * np.pi


def time(sec):
    return np.arange(round(sec * SR)) / SR


def noise(t, lo, hi, order=2):
    filt = signal.butter(order, [lo, hi], 'bandpass', fs=SR, output='sos')
    x = signal.sosfilt(filt, rng.standard_normal(len(t)))
    return x / (1e-8 + np.std(x))


def env(t, length, attack=.0002):
    return exp(-t / length) * (1 - exp(-t / attack))


def bell(t, f, decay, bend=0):
    return sin(tau * (f * t + bend * (1 - exp(-t * 70)))) * env(t, decay)


def mix(x, offset, y, amount=1):
    start = round(offset * SR)
    if start < len(x):
        x[start:start + len(y)] += amount * y[:len(x)-start]


def burst(sec, lo, hi, a=.0004):
    t = time(sec * 6)
    return noise(t, lo, hi) * env(t, sec, a)


def scatter(x, count, span, freq, amp, start=0, dur=.003):
    # A population of separate grains, e.g. gravel, grass or cloth.
    for _ in range(count):
        when = u(0, span)
        pitch = u(*freq)
        decay = dur * u(.37, 2.3)
        t = time(5 * decay)
        wave = noise(t, pitch * .65, pitch * 1.38) * env(t, decay)
        mix(x, when + start, wave, amp * u(.12, 1) * exp(-when / (.65 * span)))


def save(key, samples, peak=.8, loop=False):
    channels = 1 if samples.ndim == 1 else 2
    y = signal.sosfilt(signal.butter(2, 33, 'highpass', fs=SR, output='sos'), samples, axis=0)
    if loop:
        # Constant power splice from the extra tail into the beginning.
        n = SR
        angle = np.linspace(0, np.pi / 2, n)[:, None]
        y[:n] = np.cos(angle) * y[-n:] + np.sin(angle) * y[:n]
        y = y[:-n]
    else:
        n = min(len(y)//4, 900)
        y[-n:] *= np.linspace(1, 0, n)
        y[:10] *= np.linspace(0, 1, 10)
    y *= peak / np.max(np.abs(y))
    subprocess.run(['ffmpeg', '-nostdin', '-loglevel', 'error', '-y', '-f', 'f32le',
                    '-ac', str(channels), '-ar', str(SR), '-i', '-', '-c:a', 'libvorbis',
                    '-q:a', '4' if loop else '6', '-fflags', '+bitexact', '-flags:a', '+bitexact',
                    str(DEST / (key + '.ogg'))], input=y.astype('<f4').tobytes(), check=True)


def clack(scale=1, ring=.16):
    t = time(.165)
    x = noise(t, 920*scale, 8050*scale) * env(t, .004)
    x += .86 * noise(t, 170*scale, 980*scale) * env(t, .011)
    for f, v in [(575,.37), (1046,.31), (1890,.19), (3930,.16), (6950,.08)]:
        x += bell(t, f * scale * u(.98,1.02), u(.013,.045)) * ring * 4 * v
    return x


def gun(key, low, decay, edge, action):
    # Shock front, expansion, gas noise, bolt/contact, and a diffuse outdoor tail.
    t = time(1.85)
    x = np.zeros_like(t)
    body = (noise(t, 58, low*2.6) * .65 + bell(t, low, .11, 1.75) * 1.5)
    x += body * env(t, decay, .0012)
    x += noise(t, low*2, 1620) * env(t, decay * .44) * .99
    x += noise(t, 1300, 12400) * env(t, .011) * edge
    front = time(.0017)
    mix(x, .0003, 1 - front / .00085, edge * 4.4)
    x = np.tanh(x * 1.67)
    mix(x, .012, clack(1.15), .12)
    mix(x, action, clack(.82), .17)
    mix(x, action+.012, clack(1.2), .073)
    # Early reflections, then increasingly diffuse and darker late reflections.
    ir = noise(t, 100, 4300) * env(t, .233, .076)
    ir /= np.linalg.norm(ir)
    for when, gain in [(.017,.19),(.052,.15),(.109,.16),(.182,.13),(.234,.072),(.383,.06),(.613,.036)]:
        ir[round((when + u(-.004,.004)) * SR)] += gain
    tail = signal.fftconvolve(x, ir)[:len(t)]
    x += tail * .63
    x += noise(t, 63, 445) * env(t, decay*3.3,.042) * .19
    if key.startswith('toz'):
        mix(x,.203,clack(.54),.36)
        mix(x,.25,burst(.055,400,4300),.08)
        mix(x,.402,clack(.6),.34)
        mix(x,.418,clack(.9),.2)
    save(key, np.tanh(x*1.10), .91)


for weapon, args in dict(k74=(102,.071,1.6,.077), kedr=(145,.043,1.17,.062),
                         pm=(168,.036,1.39,.048), sokol=(84,.101,1.81,.097),
                         toz=(71,.121,.91,.083)).items():
    for i in range(3):
        gun(weapon + str(i), *args)


def splatter(x, n, start, radius, amp=1):
    for _ in range(n):
        offset = rng.random()**1.4 * radius
        t = time(u(.01,.061))
        pitch = u(370, 3410)
        y = sin(tau * pitch * t * (1 + t * u(.9,6))) * env(t, u(.001,.012), .0006)
        mix(x, offset + start, y, u(.12,1) * amp * exp(-offset / radius))


def splash(k, scale):
    t = time(.88)
    x = bell(t, 89, .043, 1.8) + noise(t, 83, 425)*env(t,.108)
    x += noise(t, 560, 3600) * env(t,.14,.037)*.98
    x += noise(t, 1660, 10500) * env(t,.13,.011)*.7
    splatter(x,105,.013,.315,.64)
    splatter(x,25,.20,.49,.33)
    scatter(x,160,.36,(1800,8300),.54)
    save(k, x, scale)


for i in range(5):
    t = time(.44)
    for key in ['dirt','grass','hard','wood','metal']:
        f = u(75,110)
        x = bell(t,f,.034,.87) + noise(t,55,243)*env(t,.044,.004)
        mix(x,u(.044,.08), burst(.031,130,880,.003),.55)
        if key=='grass':
            x += noise(t, 340,6300)*env(t,.084,.013)*.56
            scatter(x,105,.21,(1370,8600),.83)
        elif key=='dirt':
            x += noise(t, 390,3400)*env(t,.04)*.53
            scatter(x,78,.19,(530,4870),1.27,dur=.004)
        elif key=='hard':
            mix(x,.006,burst(.008,1300,6500),.8)
            mix(x,.065,burst(.021,910,4130),.43)
            scatter(x,10,.135,(1200,3200),.34)
        elif key=='wood':
            for h in [142, 267, 583, 970]:
                x += bell(t,h*u(.96,1.04),.056)*.51
            mix(x,.009,burst(.012,480,4700),.84)
            scatter(x,22,.116,(710,2150),.45)
        else:
            mix(x,.002,clack(.81,.42),.87)
            for h in [234, 402, 1108, 2074]:
                x += bell(t,h*u(.99,1.01),.112) * .4
        save('step_'+key+str(i),x,.59)
    splash('step_water'+str(i),.64)
    if i<3:
        splash('splash'+str(i),.79)
        cloth = noise(t, 380, 4420)*env(t,.116,.039)
        scatter(cloth,80,.22,(1580,6100),.34)
        mix(cloth,.082,clack(1.44),.24)
        save('gear'+str(i),cloth,.43)


for i in range(3):
    for kind in ['metal','stone','dirt','wood','soft']:
        t=time(.71)
        x=noise(t,105,525)*env(t,.034)+.73*bell(t,133,.04,2)
        if kind=='metal':
            mix(x,0,clack(.85,.73),1.08)
            for h in [511,1464,3672]:
                x+=bell(t,h*u(.97,1.03),.123)*.64
        elif kind=='soft':
            x+=noise(t,84,315)*env(t,.047)
            mix(x,.008,burst(.026,600,4200),.57)
        elif kind=='wood':
            x+=bell(t,262,.048)*1.3
            mix(x,0,burst(.01,780,6230),1.46)
            scatter(x,42,.109,(940,3420),1.04)
        else:
            mix(x,.001,burst(.014,780,7980 if kind=='stone' else 3100),1.15)
            scatter(x,53,.29,(1100,5400),.86,dur=.005)
        save('hit_'+kind+str(i),x,.74)
    x=np.zeros_like(time(.71))
    for delay, volume in [(0,1),(.116,.54),(.197,.31),(.245,.23),(.266,.11)]:
        mix(x, delay, clack(1.48,.54), volume)
    save('brass'+str(i),x,.56)


for k, times, pitch in [
        ('tap',[0,.021],1.16), ('hover',[0],1.59), ('dry',[0,.014],.86),
        ('safety',[0,.029],1.07), ('magout',[0,.044,.186,.241],.87),
        ('magin',[0,.019,.056],.56), ('bolt',[0,.046,.125,.143],.73),
        ('shell',[0,.059,.11],1.23), ('equip',[.026,.177,.221],.71),
        ('cash',[0,.063,.128,.147,.26],1.44), ('locked',[0,.04,.18,.23],.54),
        ('door',[0,.045,.121,.437,.454],.42), ('down',[0,.14,.278],.43)]:
    t=time(times[-1]+.41)
    x=np.zeros_like(t)
    for j,pos in enumerate(times):
        mix(x,pos,clack(pitch*u(.82,1.2),.37 if k=='cash' else .16),1 if j%2==0 else .56)
    if k in ['door','locked','down']:
        mix(x,times[-1],burst(.084,60,217),1.5)
        if k=='door':
            mix(x,.098,bell(time(.38),480,.15,2.55),.19)
    if k in ['magout','shell','equip','down','bolt']:
        mix(x,.018,burst(.105,360,3740,.032),.58)
    save(k, x, .48 if k in ('tap','hover') else .74)


for k in ['zip','search','med','drink','breath','hurt','crack','radio','deny','success','defeat','pulse']:
    t=time(1.42)
    x=np.zeros_like(t)
    if k=='zip':
        x=noise(t,460,6400)*env(t,.116,.018)*(.6+.4*sin(tau*t*(87+270*t)))
        mix(x,.173,clack(1.42),.49)
    elif k in ('search','med'):
        for at in [.0,.14,.218,.53,.619]:
            mix(x,at,burst(.07,u(320,720),u(3300,7300),.017),.65)
            scatter(x,32,.12,(650,5280),.54,at)
        mix(x,.34,clack(.83),.39)
    elif k=='drink':
        mix(x,0,clack(1.12),.43)
        for at in [.17,.38,.644,.827]:
            mix(x,at,burst(.079,144,716,.015),.6)
            splatter(x,19,at,.18,.35)
    elif k in ('hurt','breath'):
        x=noise(t,435,1350)*env(t,.26,.037)+.5*noise(t,2400,4100)*env(t,.28,.041)
        if k=='hurt':
            x += noise(t,66,282)*env(t,.13)*2.1+bell(t,74,.136,1.44)*2.7
        else:
            mix(x,.61,burst(.25,250,649,.049),1.11)
    elif k=='crack':
        mix(x,.001,burst(.004,820,14600),1.71)
        mix(x,.014,burst(.03,140,2300),.68)
        x+=.23*sin(tau*1860*t/(1+5*t))*env(t,.072)
    elif k=='pulse':
        x=bell(t,55,.076,.76)
        mix(x,.205,bell(time(.39),66,.064,.49),.7)
    elif k=='defeat':
        x=noise(t,46,198)*env(t,.27,.011)
        x+=bell(t,54,.36,2.28)
        mix(x,.04,burst(.104,525,3700),.26)
    else:
        end=.27 if k=='deny' else .74
        for a in ([.04,.127] if k=='deny' else [.065,.184,.50]):
            f=324 if k=='deny' else (1670 if k=='success' else 1040)
            x+=sin(tau*f*t)*np.clip((t-a)*600,0,1)*np.clip((a+.062-t)*420,0,1)*.44
        x+=noise(t,670,4910)*.154*(t<end)
        mix(x,0,clack(.91),.39)
        mix(x,end,clack(1.04),.36)
    save(k,x,.68)


def smooth_random(t, rate):
    return np.interp(t, np.arange(0,t[-1]+1/rate,1/rate), rng.random(int(t[-1]*rate)+2))


def field(key, duration):
    t=time(duration+1)
    def channel():
        slow = smooth_random(t,.67)
        gust = .28 + .7*slow + .13*smooth_random(t,4.2)
        if key=='shore':
            x=noise(t,102,310)*gust*.4
            for at in np.arange(0,duration+.25,.42):
                offset=at+u(0,.34)
                mix(x,offset,burst(.22,300,2440,.081),u(.17,1.12))
                splatter(x,80,offset,.57,.28)
                mix(x,offset,burst(.19,1750,8700,.077),u(.07,.49))
            return x
        if key=='rain':
            x=(noise(t,350,1290)*.76+noise(t,2400,10100))*(.63+.3*gust)
            for _ in range(duration*63):
                a=u(0,duration+1)
                mix(x,a,burst(u(.002,.013),u(370,970),u(2400,7860)),u(.18,1.1))
            return x
        if key=='night':
            x=noise(t,70,286)*.32+noise(t,920,2910)*.12
            for _ in range(6):
                a=sin(t*tau*u(1.3,2.5))
                b=sin(t*tau*u(13,23))
                x+=sin(t*tau*u(3840,4610)+.24*b)*np.clip(b+.12,0,1)*np.clip(a,0,1)*slow*.26
            return x
        return (noise(t,46,248)*.82+noise(t,370,1060)*.27+noise(t,1460,6610)*.094)*gust
    save(key, np.column_stack((channel(),channel())), .61, True)


for i in range(4):
    t = time(2.6)
    x=np.zeros_like(t)
    f0=u(1680,3500)
    for j in range(rng.integers(2,6)):
        a=time(u(.066,.29))
        f=f0*(1+.12*sin(a*tau*u(4,11))+u(-.14,.1)+a*u(-1.2,2.12))
        phase=tau*np.cumsum(f)/SR
        mix(x,j*.33,(sin(phase)+.19*sin(phase*2.02))*np.hanning(len(a)),u(.44,.95))
    save('bird'+str(i),x,.52)

t=time(6)
x=(noise(t,34,146)*env(t,1.47,.063)+noise(t,134,523)*env(t,.592,.056))*(.4+smooth_random(t,6))
for at in [.0,.22,.27,.67,1.563,2.14]:
    mix(x,at,burst(.223,38,246),.76)
save('thunder',x,.86)
for key, length in [('wind',23),('night',17),('shore',15),('rain',17)]:
    field(key, length)


# A low-revving marine engine, exhaust flutter and propeller wash.
rng = np.random.default_rng(2102)
t = time(9)
rate = 51 + .83*sin(t*3.4)+.42*sin(t*11)+.26*sin(t*26.22)
phase = np.cumsum(rate) * tau/SR
exhaust = (.42 + .58 * np.maximum(0,sin(phase))**4) * noise(t, 61, 509)
motor = .43*exhaust + .07*noise(t,660,4320) + .16*noise(t,230,1390)
for h, amp in [(.5,.18),(1,.71),(2,.47),(3,.32),(4,.24),(5,.13),(7,.11),(9,.079),(13,.04)]:
    motor += amp*sin(phase*h + h*.31) * (1+.071*sin(t*4*h))
save('motor', np.column_stack([motor,motor]), .69, True)
t = time(2.25)
x = np.zeros_like(t)
for at in [.02,.58]:
    a = time(.53)
    sig0 = np.zeros_like(a)
    for freq in [292,353]:
        p = tau*(freq*a+.21*exp(-a*46)+.029*sin(a*78))
        sig0 += sin(p) + .49*sin(2*p)+.31*sin(3*p)+.19*sin(4*p)
    mix(x,at, np.tanh(sig0*.61)*np.clip(a*55,0,1)*np.clip((.41-a)*19,0,1))
for offset,gain in [(.123,.26),(.332,.15),(.465,.075),(.61,.032)]:
    mix(x,offset,x.copy(),gain)
save('horn',x,.66)
print(len(list(DEST.glob('*.ogg'))), 'sound files')
